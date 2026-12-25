extends TestCase
## The town's money (#2206, TownMoney, payday), on the social lab's town (the game's ValleyFolk on tokens):
## - the wages are handed out once, at noon, on a payday and no other day;
## - a quarrel over a debt: the man owed opens it and the man who owes has his own lines; with the deputy by,
##   the man owed asks him; "Pay the man." is the word's first offer, and he pays what his pocket holds (all
##   of it, a part, or nothing and says so); paid off, the two have no debt to quarrel over again;
## - asked and left alone, the man owed holds it against the deputy;
## - a picked pocket is the money in it, and comes back from a jailed thief;
## - a payday's plan: more may happen, and a man paid today is asked for what he owes; men at their drink pay the house;
## - a man told to pay who turns on the deputy doesn't then square up to the woman he owes;
## - T by a dispute is an offer, not an error; sums are said in words; the money is kept in the save.

const Run := preload("res://experiments/social_lab/lab_run.gd")

var t: RefCounted


func after_each() -> void:
	StoryState.clear("nolaw.deputy")
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


## The saloon on a payday evening (day 8, the second Saturday), you 30 m off.
func _saloon(day := 8, h := 20.5) -> TownHappenings:
	t = Run.make(11, self)
	t.set_clock(day, h)
	t.place_all()
	if t.areas.has("hall:saloon"):
		t.you = (t.areas["hall:saloon"] as Dictionary).duplicate()
		t.harlan.position = t.you.pos + Vector3(0.0, 0.0, 30.0)
	return t.folk.happen


func _run(hp: TownHappenings, s: float) -> void:
	for i in int(s * 60.0):
		hp.step(1.0 / 60.0, t.harlan)


func _said(prefix: String) -> Array:
	return (t.folk.heard as Array).filter(func(e: Array) -> bool: return String(e[1]).begins_with(prefix))


func _answers(hp: TownHappenings, ans: String) -> void:
	var at: Dictionary = (hp.d.word.mind as Dictionary).at
	at.backs_off = 99.0 if ans == "backs_off" else -99.0
	at.mouths_goes = 99.0 if ans == "mouths_goes" else -99.0
	at.mouths_stays = 99.0 if ans == "mouths_stays" else -99.0


## `owes` and `to` put 2 m apart and quarrelling over the debt, you 3 m off with the badge on (or 30 m without).
func _quarrel(hp: TownHappenings, owes: StringName, to: StringName, by := true) -> Dictionary:
	hp.stand_aside("test")
	for pid: StringName in [owes, to]:
		t.folk.state[pid] = &"in"
	t._token(owes).position = t._token(to).position + Vector3(2.0, 0.0, 0.0)
	if by:
		StoryState.set_fact("nolaw.deputy", true)
		t.harlan.position = t._token(to).position + Vector3(1.0, 0.0, 3.0)
	check(hp._start_dispute({"a": owes, "b": to, "over": "debt"}), "%s and %s fall out over the debt" % [owes, to])
	return hp.running[0] if not hp.running.is_empty() else {}


func test_wages_are_paid_once_at_noon_on_a_payday() -> void:
	var hp := _saloon(8, 11.0)
	var m := hp.money
	var before := m.has(&"miner")
	hp.step(0.1, t.harlan)
	check_eq(m.has(&"miner"), before, "before noon nobody's paid")
	check(not m.paid_today(&"miner"), "and the miner isn't a paid man yet")
	t.set_clock(8, 12.5)
	hp.step(0.1, t.harlan)
	check_eq(m.has(&"miner"), before + int(hp.d.money.wages.miner), "at noon the miner has his week's")
	check(m.paid_today(&"miner") and not m.paid_today(&"barkeep"), "a paid man; the barkeep draws no wage")
	hp.step(0.1, t.harlan)
	t.set_clock(8, 21.0)
	hp.step(0.1, t.harlan)
	check_eq(m.has(&"miner"), before + int(hp.d.money.wages.miner), "once, not every look")
	t.set_clock(10, 13.0)  # (a Monday)
	hp.step(0.1, t.harlan)
	check_eq(m.has(&"miner"), before + int(hp.d.money.wages.miner), "and not on a Monday")
	check_eq(m.has(&"nobody_at_all"), int(hp.d.money.pocket), "a man never counted has the town's pocket")


func test_sums_are_said_in_words() -> void:
	check_eq(TownMoney.words(400), "four dollars", "400 cents")
	check_eq(TownMoney.words(60), "sixty cents", "60 cents")
	check_eq(TownMoney.words(250), "two dollars and a half", "250 cents")
	check_eq(TownMoney.words(3100), "thirty-one dollars", "3100 cents")
	check_eq(TownMoney.words(240), "two dollars and forty cents", "240 cents")
	check_eq(TownMoney.words(100), "one dollar", "100 cents")
	check_eq(TownMoney.words(1), "one cent", "1 cents")


func test_the_man_owed_asks_the_deputy_and_pay_the_man_moves_the_money() -> void:
	var hp := _saloon()
	hp.step(0.1, t.harlan)  # (the wages)
	var m := hp.money
	var owes := &"section_hand"
	var to := &"saloon_girl"
	check(m.debt(owes, to) == 400 and m.has(owes) >= 400, "the section hand owes her four dollars and has been paid (%d on him)" % m.has(owes))
	var h := _quarrel(hp, owes, to)
	if h.is_empty():
		return
	check_eq(StringName(h.a), to, "the one owed opens it")
	check(not _said("happen.debt.0").is_empty() and StringName(String(_said("happen.debt.0")[0][0])) == to, "with her line: %s" % [_said("happen.debt")])
	_run(hp, 12.0)
	check(not _said("happen.debt.owes").is_empty(), "and the man who owes answers with his own")
	check(_said("happen.debt.owes").all(func(e: Array) -> bool: return StringName(String(e[0])) == owes) \
			and _said("happen.debt.0").all(func(e: Array) -> bool: return StringName(String(e[0])) == to), "neither says the other's")
	var asked := _said("happen.debt.ask")
	check(asked.size() == 1 and StringName(String(asked[0][0])) == to, "she asks the deputy, once: %s" % [asked])
	check(asked.is_empty() or String(asked[0][2]).contains("four dollars"), "naming the sum")
	check_eq(hp.trouble.options(t.harlan), ["pay_up", "break_it_up"], "the word's first offer is Pay the man.")
	check(hp.log.any(func(x: Array) -> bool: return x[0] == "keys" and String(x[2]) == "T: \"Pay the man.\""), "and you're told the key as she asks (#2230: %s)" % [hp.log.filter(func(x: Array) -> bool: return x[0] == "keys")])
	_answers(hp, "mouths_stays")
	check_eq(String(hp.trouble.word(t.harlan, "pay_up").get("answer", "")), "mouths_stays", "told, he mouths off and stays")
	check_eq(hp.trouble.options(t.harlan)[0], "pay_up", "and Pay the man. is still the first offer")
	_answers(hp, "backs_off")
	var hers := m.has(to)
	var his := m.has(owes)
	var out: Dictionary = hp.trouble.word(t.harlan, "pay_up")
	check_eq(String(out.get("to", "")), String(owes), "said to the man who owes")
	check_eq(int(out.get("paid", 0)), 400, "he pays it")
	check(m.has(to) == hers + 400 and m.has(owes) == his - 400, "four dollars from his pocket to hers")
	check(m.debt(owes, to) == 0 and m.are_quits(owes, to), "and they're quits")
	check(not _said("happen.debt.pays").is_empty() and hp.running.is_empty(), "he says so, and the quarrel's over")
	_run(hp, 3.0)
	check(not _said("happen.debt.thanks").is_empty(), "she thanks the deputy")
	var rec := {}
	for r: Dictionary in t.folk.news.records:
		if r.get("happen", &"") == &"paid_up":
			rec = r
	check(not rec.is_empty(), "the town has it: who paid whom")
	check_eq(hp.friction(owes, to, "stand", "stand"), "grudge", "no debt to fall out over again: he holds a grudge for being made to")
	hp.grudges.clear()
	check_eq(hp.friction(owes, to, "stand", "stand"), "", "and without it, nothing")


func test_he_pays_what_his_pocket_holds_or_says_he_has_nothing() -> void:
	var hp := _saloon()
	var m := hp.money
	var owes := &"loudmouth"
	var to := &"barkeep"
	m.cents[owes] = 20
	var h := _quarrel(hp, owes, to)
	if h.is_empty():
		return
	_answers(hp, "backs_off")
	var out: Dictionary = hp.trouble.word(t.harlan, "pay_up")
	check_eq(int(out.get("paid", 0)), 20, "twenty cents is what he has")
	check_eq(m.debt(owes, to), 3080, "the rest still owing")
	check(not _said("happen.debt.pays.part").is_empty() and _said("happen.debt.pays.sour").is_empty(), "and he says it's all he has: %s" % [_said("happen.debt")])
	check_eq(hp.friction(owes, to, "stand", "stand"), "debt", "still a debt between them")
	_run(hp, 3.0)
	h = _quarrel(hp, owes, to)
	if h.is_empty():
		return
	out = hp.trouble.word(t.harlan, "pay_up")
	check_eq(int(out.get("paid", 0)), 0, "with nothing on him nothing's paid")
	check(not _said("happen.debt.broke").is_empty() and hp.running.is_empty(), "he says so, and it's settled")


func test_asked_and_left_alone_the_one_owed_holds_it() -> void:
	var hp := _saloon()
	hp.step(0.1, t.harlan)
	var h := _quarrel(hp, &"section_hand", &"saloon_girl")
	if h.is_empty():
		return
	var before: float = float(t.folk.regard.opinions(&"saloon_girl").get("respect", 0.0))
	_run(hp, 80.0)
	check(hp.running.is_empty() and bool(h.asked), "asked, and it ran to its own end")
	check(float(t.folk.regard.opinions(&"saloon_girl").get("respect", 0.0)) < before, "she thinks the less of the deputy for it")
	check_eq(hp.money.debt(&"section_hand", &"saloon_girl"), 400, "and she's still owed")


func test_no_asking_without_the_badge_or_for_a_debt_not_his_own() -> void:
	var hp := _saloon()
	var h := _quarrel(hp, &"section_hand", &"saloon_girl", false)
	if h.is_empty():
		return
	t.harlan.position = t._token(&"saloon_girl").position + Vector3(1.0, 0.0, 3.0)
	_run(hp, 10.0)
	check(_said("happen.debt.ask").is_empty(), "no badge, no asking")
	hp.stand_aside("test")
	StoryState.set_fact("nolaw.deputy", true)
	check_eq(hp.money.debtor_of(&"shift_boss", &"wagonwright"), &"", "the mine's account isn't Garrow's own to pay")
	h = _quarrel(hp, &"shift_boss", &"wagonwright")
	if h.is_empty():
		return
	_run(hp, 10.0)
	check(_said("happen.debt.ask").is_empty(), "so nobody asks the deputy for it")
	check_eq(hp.trouble.options(t.harlan), ["break_it_up", "easy"], "and the word by a dispute is an offer, not an error")


func test_a_picked_pocket_is_the_money_in_it() -> void:
	var hp := _saloon()
	hp.step(0.1, t.harlan)
	var m := hp.money
	var thief := &"drifter"
	var owner := &"miner"
	var had := m.has(owner)
	var his := m.has(thief)
	check(had > 0, "the miner has his pay on him")
	hp.took(t._token(thief), t._token(owner), "a purse", t.harlan)
	check(m.has(owner) == 0 and m.has(thief) == his + had, "the purse is what was in it")
	hp.on_law(&"jailed", thief)
	check(m.has(owner) == had and m.has(thief) == his, "and it goes back from a jailed thief")


func test_the_money_is_kept_in_the_save() -> void:
	var hp := _saloon()
	hp.step(0.1, t.harlan)
	var m := hp.money
	m.settle(&"section_hand", &"saloon_girl")
	var s: Dictionary = JSON.parse_string(JSON.stringify(hp.to_dict()))
	var cents := m.has(&"saloon_girl")
	m.cents.clear()
	m.owed.clear()
	m.quits.clear()
	m.paid_day = -1
	hp.from_dict(s)
	check_eq(hp.money.has(&"saloon_girl"), cents, "what she has")
	check(hp.money.are_quits(&"section_hand", &"saloon_girl") and hp.money.debt(&"loudmouth", &"barkeep") == 3100, "who's quits and who still owes")
	check_eq(hp.money.paid_day, 8, "and that the wages were paid")


func test_the_payday_men_are_in_of_a_saturday_and_rows_other_days() -> void:
	var hp := _saloon()
	var folk: ValleyFolk = t.folk
	var men := [&"shift_boss", &"hardware", &"wagonwright", &"swede", &"night_miner", &"section_hand", &"gallegos_son", &"joiner", &"bank_clerk"]
	var tables: Dictionary = folk.data.set.tables
	for pid: StringName in men:
		var p: Dictionary = folk._person(pid)
		check(not p.is_empty(), "%s is one of the town's people" % pid)
		if p.is_empty():
			continue
		var pay: Dictionary = folk.block_now(p, 21.0, &"payday")
		check(String(pay.get("do", "")) == "drink" and pay.has("at"), "%s is at his drink at nine on a payday: %s" % [pid, pay])
		var spot: Dictionary = folk.data.spots.get(String(pay.get("at", "")), {})
		check(not spot.is_empty(), "%s's spot is one of the town's" % pid)
		if spot.has("chair"):
			var id := String(spot.chair)
			check(tables.has(id.get_slice("_", 0)) and id.get_slice("_", 1) in ["n", "e", "s", "w"], "%s's chair is at one of the room's tables: %s" % [pid, id])
		var plain: Dictionary = folk.block_now(p, 21.0, &"ordinary")
		check(plain.has("in") and not plain.has("at"), "%s is a row on the book any other night: %s" % [pid, plain])
	check(hp != null, "")


func test_a_payday_may_hold_more_and_an_ordinary_day_asks_for_no_debt() -> void:
	var hp := _saloon(8, 12.5)
	var pay: Dictionary = hp.d.payday
	for day: int in [1, 8, 15, 22, 29, 36]:
		check(Calendar.is_payday(day), "day %d is a payday" % day)
		hp.due.clear()
		var due: Array = hp.plan(day)
		check(due.filter(func(x: Dictionary) -> bool: return x.has("with")).size() <= int(pay.debts), "at most %d debt asked for a payday" % int(pay.debts))
		var four: int = due.filter(func(x: Dictionary) -> bool: return not x.has("with") and x.kind != "stay" and not x.has("late")).size()
		check(four <= int(pay.max_a_day), "at most %d of the four on a payday (%d)" % [int(pay.max_a_day), four])
	for day: int in [3, 4, 5, 10]:
		hp.due.clear()
		var due: Array = hp.plan(day)
		check(due.all(func(x: Dictionary) -> bool: return not x.has("with")), "no debts asked for on day %d" % day)
		check(due.filter(func(x: Dictionary) -> bool: return x.kind != "stay" and not x.has("late")).size() <= int(hp.d.max_a_day), "and no more than ever")
	hp.due.clear()


func test_a_planned_debt_starts_between_its_own_two() -> void:
	var hp := _saloon(8, 20.0)
	hp.step(0.1, t.harlan)
	hp.stand_aside("test")
	hp.due.clear()
	for pid: StringName in [&"section_hand", &"saloon_girl"]:
		t.folk.state[pid] = &"in"
	t._token(&"section_hand").position = t._token(&"saloon_girl").position + Vector3(2.0, 0.0, 0.0)
	hp.due.append({"kind": "dispute", "h": 20.0, "tries": 0, "book": "saloon_girl+section_hand", "with": ["saloon_girl", "section_hand"]})
	_run(hp, 1.0)
	check(hp.due.is_empty() and hp.running.size() == 1, "it starts: %s" % [hp.log.slice(-3)])
	if hp.running.is_empty():
		return
	var h: Dictionary = hp.running[0]
	check(StringName(h.a) == &"saloon_girl" and StringName(h.b) == &"section_hand" and String(h.over) == "debt", "between her and the man who owes her, over the debt: %s" % [h])
	var s: Dictionary = JSON.parse_string(JSON.stringify(hp.to_dict()))
	check(s != null, "and a due debt goes in the save")


## An appointment the town keeps (#1941, #2206): before a planned asking the one owed says so, and when,
## to whoever's beside her; once; not in the man's own hearing; and the asking then comes at its hour.
func test_the_one_owed_says_beforehand_when_she_means_to_ask() -> void:
	_foretold(true)


func test_she_says_it_near_the_hour_whether_harlan_is_by_or_not() -> void:
	_foretold(false)


func _foretold(you_by: bool) -> void:
	# (Said before anything is running: not under `happen.`'s need of a happening, which Speech refused it by.)
	var needs := Speech.needs_of("happen.debt.means")
	check(needs.has("planned") and needs.has("to") and not needs.has("happening"), "it needs the plan and a listener, not a happening: %s" % [needs])
	check_eq(TownHappenings.hour_words(21.3), "half past nine", "the half hour after")
	check_eq(TownHappenings.hour_words(21.6), "ten", "the hour after")
	check_eq(TownHappenings.hour_words(21.0), "nine", "on the hour")
	check_eq(TownHappenings.hour_words(23.8), "midnight", "midnight")
	var hp := _saloon(8, 20.0)
	hp.step(0.1, t.harlan)
	hp.stand_aside("test")
	hp.due.clear()
	for pid: StringName in [&"section_hand", &"saloon_girl", &"barkeep"]:
		t.folk.state[pid] = &"in"
	var her: Vector3 = t._token(&"saloon_girl").position
	t._token(&"section_hand").position = her + Vector3(8.0, 0.0, 0.0)
	t._token(&"barkeep").position = her + Vector3(1.5, 0.0, 0.0)
	hp.due.append({"kind": "dispute", "h": 22.3, "tries": 0, "book": "saloon_girl+section_hand", "with": ["saloon_girl", "section_hand"]})
	_run(hp, 8.0)
	check(_said("happen.debt.means").is_empty(), "at eight, more than an hour and a half before, nothing: %s" % [_said("happen.debt.means")])
	check(hp.speech_planned("dispute", t._token(&"saloon_girl"), {}), "the script's `planned` holds for her")
	check(not hp.speech_planned("dispute", t._token(&"barkeep"), {}), "and not for the barkeep")
	t.set_clock(8, 21.2)
	t._token(&"section_hand").position = her + Vector3(2.0, 0.0, 0.0)
	_run(hp, 8.0)
	check(_said("happen.debt.means").is_empty(), "not with the man himself in hearing")
	t._token(&"section_hand").position = her + Vector3(8.0, 0.0, 0.0)
	# A scene has the town (the murder at the card table: the room is silent till the barman): not a word.
	var scene := SceneHold.new()
	SceneHold.live.append(scene)
	_run(hp, 8.0)
	SceneHold.live.erase(scene)
	scene.free()
	check(_said("happen.debt.means").is_empty(), "nothing while a scene has the town: %s" % [_said("happen.debt.means")])
	# Kept for Harlan to be by (#2248), but not for ever: `last_h` before the asking it's said with him or without.
	_run(hp, 8.0)
	check(_said("happen.debt.means").is_empty(), "an hour before, with Harlan off across town, it's kept: %s" % [_said("happen.debt.means")])
	if you_by:
		t.harlan.position = her + Vector3(0.0, 0.0, 4.0)
	else:
		t.set_clock(8, 22.0)
	_run(hp, 8.0)
	var said := _said("happen.debt.means")
	check_eq(said.size(), 1, "she says it once: %s" % [said])
	if said.size() == 1:
		var text := String(said[0][2])
		check(text.contains("four dollars") and text.contains("half past ten"), "the sum and the hour: %s" % text)
		check(not text.contains("{"), "no slot left: %s" % text)
	_run(hp, 12.0)
	check_eq(_said("happen.debt.means").size(), 1, "and not again")
	check(hp.running.is_empty() and hp.due.size() == 1, "the asking is still to come")
	t.set_clock(8, 22.35)
	t._token(&"section_hand").position = her + Vector3(2.0, 0.0, 0.0)
	_run(hp, 1.0)
	check(hp.running.size() == 1 and String(hp.running[0].get("over", "")) == "debt", "and at its hour it comes: %s" % [hp.log.slice(-3)])
	check(not hp.speech_planned("dispute", t._token(&"saloon_girl"), {}), "then it's no longer planned")


func test_men_at_their_drink_pay_the_house() -> void:
	var hp := _saloon(8, 20.1)
	var m := hp.money
	hp.step(0.1, t.harlan)
	var p: Dictionary = t.folk._person(&"night_miner")
	check_eq(String(t.folk.block_now(p, 20.6).get("do", "")), "drink", "the young miner's at his drink at half past eight")
	t.folk.state[&"night_miner"] = &"in"
	var his := m.has(&"night_miner")
	var house := m.has(&"barkeep")
	hp.step(0.1, t.harlan)
	check_eq(m.has(&"night_miner"), his, "nothing between rounds")
	t.set_clock(8, 20.6)
	hp.step(0.1, t.harlan)
	check_eq(m.has(&"night_miner"), his - int(hp.d.money.drink_c), "a drink's price off him the next half hour")
	check(m.has(&"barkeep") >= house + int(hp.d.money.drink_c), "and into the house's till")
	hp.step(0.1, t.harlan)
	check_eq(m.has(&"night_miner"), his - int(hp.d.money.drink_c), "once a round")
	m.cents[&"night_miner"] = 5
	t.set_clock(8, 21.1)
	hp.step(0.1, t.harlan)
	check_eq(m.has(&"night_miner"), 5, "a man without the price isn't served on the book")


func test_told_to_pay_he_may_turn_on_the_deputy_but_never_fights_her() -> void:
	var hp := _saloon()
	hp.step(0.1, t.harlan)
	var h := _quarrel(hp, &"section_hand", &"saloon_girl")
	if h.is_empty():
		return
	var at: Dictionary = (hp.d.word.mind as Dictionary).at
	at.backs_off = -99.0
	at.mouths_goes = -99.0
	at.mouths_stays = -99.0  # (none of the three: he escalates)
	var out: Dictionary = hp.trouble.word(t.harlan, "pay_up")
	check_eq(String(out.get("answer", "")), "escalates", "he turns on the deputy")
	_run(hp, 2.0)
	check(not hp.running.any(func(x: Dictionary) -> bool: return x.kind == "fight"), "and there's no fist fight with her: %s" % [hp.running.map(func(x: Dictionary) -> String: return String(x.kind))])
	check_eq(hp.money.debt(&"section_hand", &"saloon_girl"), 400, "she's still owed")
