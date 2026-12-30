extends TestCase
## The street at dusk and the saloon's last hour (#2238), on the social lab's town (the game's ValleyFolk and
## TownHappenings on tokens, no bodies):
## - from half past six to half past eight, a payday and an ordinary day, the day's book has somebody on Main Street in
##   every ten minutes, and never a crowd;
## - every night something is planned for the saloon's late hours, with a cast the book has; its men not there when the
##   hour comes, another of the late things is tried;
## - a cut for a debt: twice the debt or none of it, as the cards fell, and the men quits; broken off, the debt stands;
## - closing: the last call, a drinker's answer, time, the bar pouring no more, you told last; nobody there to call to,
##   nothing said; the next day it's open.

const Run := preload("res://experiments/social_lab/lab_run.gd")
## The evening the player finds after No Law's night (Earl at the undertaker's), and the town with him alive.
const STORIES := [{}, {"nolaw.earl": "undertaker", "nolaw.murder": "earl", "nolaw.morning": "done"}]

var t: RefCounted


func after_each() -> void:
	StoryState.clear()
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


func _town(day: int, h: float, story := {}) -> TownHappenings:
	if t != null:
		t.close()
	StoryState.clear()
	t = Run.make(11, self)
	for k: String in story:
		StoryState.set_fact(k, story[k])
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


## Out on Main Street by the day's book at `h`: at a spot on a lot's walk, or on a round whose every leg is.
func _out(h: float) -> Array:
	var folk: ValleyFolk = t.folk
	var out: Array = []
	for p: Dictionary in folk.data.people:
		if p.has("act") or not p.has("day"):
			continue
		var best := {}
		for b: Dictionary in FolkDayBook.blocks_of(p, folk.day_kind(folk.town_day())):
			if float(b.from) <= h and (not b.has("if") or FolkDayBook.story_holds(b.get("if"))):
				best = b
		var legs: Array = best.get("round", [best])
		if not best.is_empty() and legs.all(func(l: Dictionary) -> bool:
				var sp: Dictionary = folk.spot(l.at) if l.has("at") else {}
				return sp.has("lot") and float((sp.at as Array)[1]) < 0.0):
			out.append(String(p.id))
	return out


func test_somebody_is_on_the_street_all_through_dusk() -> void:
	for story: Dictionary in STORIES:
		for day: int in [1, 3]:
			_town(day, 18.5, story)
			for i in 12:
				var h := 18.5 + i / 6.0
				var who := _out(h)
				check(not who.is_empty(), "day %d, %.2f: somebody's on Main Street %s" % [day, h, who])
				check(who.size() <= 8, "and it's no crowd (%d)" % who.size())


func test_something_late_is_planned_every_night() -> void:
	for story: Dictionary in STORIES:
		var hp := _town(3, 13.0, story)
		var kinds := {}
		var none := []
		for day in range(1, 31):
			t.set_clock(day, 13.0)
			hp.due.clear()
			var late := hp.plan(day).filter(func(x: Dictionary) -> bool: return x.has("late") and float(x.h) <= 24.25)
			if late.size() != 1:
				none.append(day)
				continue
			var x: Dictionary = late[0]
			kinds[x.kind] = int(kinds.get(x.kind, 0)) + 1
			check(float(x.h) >= 22.75 and hp.book_cast(String(x.kind), float(x.h)) != "", "day %d: %s at %.2f, cast from the book" % [day, x.kind, x.h])
		check(none.is_empty(), "one thing late every night of thirty (none on %s)" % [none])
		check(kinds.size() >= 2, "and not the same thing every night: %s" % kinds)


func test_the_late_one_tries_the_next_when_its_men_are_gone() -> void:
	var hp := _town(3, 23.5)
	hp.due.clear()
	hp.planned_day = t.folk.town_day()
	var started := {}
	for then: Array in [["stay"], []]:
		hp.running.clear()
		hp.due.clear()
		hp.due.append({"kind": "cut", "h": 23.4, "tries": 0, "late": true, "until": 24.75, "then": then})
		hp.money.owed.clear()  # (nobody owes anybody: no cut to be had)
		hp._look = 0.0
		hp.step(1.0 / 60.0, t.harlan)
		started[then.size()] = hp.running.map(func(h: Dictionary) -> String: return h.kind)
	check_eq(started[1], ["stay"], "no debt to cut for: a man won't go instead")
	check_eq(started[0], [], "nothing else to try: it waits for its hour to pass")


func _cut_pair(hp: TownHappenings) -> Dictionary:
	# (The lab's folk stand in one area: the two put across the table from each other.)
	t._token(&"earl").position = t._token(&"drifter").position + Vector3(1.6, 0.0, 0.0)
	return hp.last.cast()


func test_a_cut_doubles_the_debt_or_clears_it() -> void:
	var seen := {}
	for go in 12:
		var hp := _town(3, 23.0)
		var c := _cut_pair(hp)
		check_eq(c, {"a": &"drifter", "b": &"earl"}, "the man who owes two dollars and the man he owes")
		hp.rng.seed = go
		if not hp.start("cut"):
			check(false, "it starts: %s" % [hp.log.slice(-3)])
			return
		check(not hp.is_free(&"earl") and hp.last.cast().is_empty(), "the two are taken while it's on")
		var ca := Poker.rank(int(hp.last.now.ca))
		var cb := Poker.rank(int(hp.last.now.cb))
		check(ca != cb, "a tie's cut again")
		_run(hp, 25.0)
		check(hp.last.now.is_empty(), "and it's done")
		var won := ca > cb
		seen[won] = true
		check_eq(hp.money.debt(&"drifter", &"earl"), 0 if won else 400, "%s against %s: %s" % [Poker.RANK_WORDS[ca], Poker.RANK_WORDS[cb], "clear" if won else "doubled"])
		check_eq(hp.money.are_quits(&"drifter", &"earl"), won, "quits only when he's clear")
		var last: Array = _said("happen.cut.square" if won else "happen.cut.double")
		check_eq(last.size(), 1, "the man he owes says so")
		check(_said("happen.cut.").all(func(e: Array) -> bool: return not "{" in String(e[2])), "in words: %s" % [_said("happen.cut.")])
		check(String(_said("happen.cut.card")[0][2]).to_lower().contains(Poker.RANK_WORDS[ca]), "he reads out the card he drew")
	check_eq(seen.size(), 2, "it falls both ways")


func test_a_cut_broken_off_leaves_the_debt() -> void:
	var hp := _town(3, 23.0)
	_cut_pair(hp)
	check(hp.start("cut"), "it starts")
	_run(hp, 1.0)
	t.folk.state[&"earl"] = &"going"
	_run(hp, 1.0)
	check(hp.last.now.is_empty(), "he's gone from the table: it's off")
	check_eq(hp.money.debt(&"drifter", &"earl"), 200, "and the two dollars stand")


func test_closing() -> void:
	for day: int in [1, 3]:
		var hp := _town(day, 1.4)
		check_eq(t.folk.town_day(), day - 1, "the small hours are the day before's")
		t.set_clock(day + 1, 1.4)
		t.place_all()
		hp.due.clear()
		hp.planned_day = t.folk.town_day()
		_run(hp, 1.0)
		check(_said("happen.last.").is_empty() and not hp.last.shut(), "not yet")
		t.set_clock(day + 1, 1.55)
		_run(hp, 6.0)
		check_eq(_said("happen.last.call").size(), 1, "the last call, once")
		check_eq(_said("happen.last.answer").size(), 1, "and an answer")
		check(not hp.last.shut(), "he still pours")
		t.set_clock(day + 1, 1.96)
		_run(hp, 6.0)
		check_eq(_said("happen.last.time").size(), 1, "time, once")
		check(hp.last.shut(), "and the bar's shut")
		check_eq(hp.history.filter(func(e: Dictionary) -> bool: return e.kind == "closing").size(), 1, "the night's closing kept")
		check(_said("happen.last.you").is_empty(), "nothing to you, who aren't there")
		t.set_clock(day + 1, 10.5)
		_run(hp, 1.0)
		check(not hp.last.shut(), "open again next day")


func test_the_murder_s_night_has_its_own_closing() -> void:
	for morning: bool in [false, true]:
		var hp := _town(3, 1.55, {"nolaw.murder": "earl"})
		if morning:
			StoryState.set_fact("nolaw.morning", "done")
		hp.due.clear()
		hp.planned_day = t.folk.town_day()
		_run(hp, 1.0)
		check_eq(_said("happen.last.call").size(), 1 if morning else 0, "the last call, the morning after come: %s" % morning)
