extends TestCase
## Free roam's small happenings (#993, TownHappenings). Run on the social lab's town (the game's ValleyFolk,
## TownNews, TownRegard, TownLaw and TownBarks on tokens, no bodies), each way once:
## - the day planned from its book: seeded, at most `max_a_day`, at hours the day puts a cast together;
##   nothing planned or running, `step` is one check;
## - a dispute: two men whose ties clash argue, rising; settled by Harlan's word, by standing between them,
##   cowed by his gun; left alone it ends its own way (one walks off: news; a shove: the town's fight, and
##   the deputy by who lets it go looked away); the town remembers how it ended and who stepped in;
## - a minor theft: seen, the owner cries out and holds it; G takes the thief (the arrest answered), walked
##   in he's jailed till morning; let go he's bolder; unseen, the owner finds it gone and tells Harlan;
##   left alone with the deputy by, looked away;
## - the next day the men who saw it still tell it.

const Run := preload("res://experiments/social_lab/lab_run.gd")

var t: RefCounted


func after_each() -> void:
	StoryState.clear("nolaw.deputy")
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


## The lab's town on day 2 at `h`, Harlan in the saloon's bar room. Returns the free men there.
func _saloon(h := 19.5) -> Array[StringName]:
	t = Run.make(7, self)
	t.set_clock(2, h)
	t.place_all()
	var out: Array[StringName] = []
	if not t.areas.has("hall:saloon"):
		return out
	t.you = (t.areas["hall:saloon"] as Dictionary).duplicate()
	t.harlan.position = t.you.pos + Vector3(0.0, 0.0, 9.0)
	for id: StringName in t.in_area("hall:saloon", false):
		if t.folk.happen.is_free(id):
			out.append(id)
	out.sort()
	return out


## Two free men of `men` with a friction, put 2 m apart (ties first). [] if none.
func _pair(men: Array[StringName]) -> Array[StringName]:
	var hp: TownHappenings = t.folk.happen
	var best: Array[StringName] = []
	for a: StringName in men:
		for b: StringName in men:
			if String(a) >= String(b):
				continue
			var da := String(t.folk.block_now(t.folk._person(a), t.folk.hour()).get("do", ""))
			var db := String(t.folk.block_now(t.folk._person(b), t.folk.hour()).get("do", ""))
			if hp.friction(a, b, da, db) == "":
				continue
			if best.is_empty() or hp.tie(a, b) != "":
				best = [a, b]
	if not best.is_empty():
		t._token(best[1]).position = t._token(best[0]).position + Vector3(2.0, 0.0, 0.0)
	return best


func _record(verb: StringName) -> Dictionary:
	for i in range(t.folk.news.records.size() - 1, -1, -1):
		var r: Dictionary = t.folk.news.records[i]
		if r.get("happen", &"") == verb:
			return r
	return {}


func _law(verb: StringName) -> Dictionary:
	for i in range(t.folk.news.records.size() - 1, -1, -1):
		var r: Dictionary = t.folk.news.records[i]
		if r.get("law", &"") == verb:
			return r
	return {}


func _said(from: int, prefix: String) -> Array:
	return (t.folk.heard as Array).slice(from).filter(func(e: Array) -> bool: return String(e[1]).begins_with(prefix))


func _clean(line: String) -> bool:
	return line != "" and not "{" in line and not "  " in line


func test_the_day_is_planned_from_its_book() -> void:
	var men := _saloon(12.0)
	var hp: TownHappenings = t.folk.happen
	var a := hp.plan(2).duplicate(true)
	hp.due.clear()
	var b := hp.plan(2).duplicate(true)
	check(str(a) == str(b), "the same day plans the same (%s / %s)" % [a, b])
	var kinds := {}
	var max_n := 0
	for day in range(2, 22):
		hp.due.clear()
		# (the last hour's own, #2238, is planned outside the cap and has its own hours: test_last_hour's)
		var p := hp.plan(day).filter(func(x: Dictionary) -> bool: return not x.has("late"))
		# (the house's own, a man who won't go, is planned outside the cap, #2206: test_town_trouble's; a payday
		# has its own cap and its debts asked for: test_town_money's)
		if Calendar.is_payday(day):
			check(p.filter(func(x: Dictionary) -> bool: return x.kind != "stay" and not x.has("with")).size() <= int(hp.d.payday.max_a_day), "a payday's cap (day %d)" % day)
		else:
			max_n = maxi(max_n, p.filter(func(x: Dictionary) -> bool: return x.kind != "stay").size())
		for x: Dictionary in p:
			kinds[x.kind] = int(kinds.get(x.kind, 0)) + 1
			var hs: Array = (hp.d.hours as Dictionary)[x.kind]
			check(float(x.h) >= float(hs[0]) and float(x.h) <= float(hs[1]) + 0.25, "%s at %.2f, in its hours %s" % [x.kind, x.h, hs])
	check(max_n <= int(hp.d.max_a_day), "at most %d an ordinary day (%d)" % [hp.d.max_a_day, max_n])
	check(kinds.has("dispute") and kinds.has("theft"), "both kinds come up over twenty days: %s" % kinds)
	check(hp._cast_from_book("dispute", 19.5), "the book puts a dispute's cast together at half seven")
	check(not hp._cast_from_book("dispute", 4.0), "and none at four in the morning")
	# Nothing planned or running: one check and out.
	hp.due.clear()
	hp.planned_day = t.folk.town_day()
	# The best of five batches (a shared runner's hiccups land in one), against 20 us: a step a frame, 0.1% of the
	# 14 ms. (#7105 was red at 2.002 against a 2 us bound: too tight for CI's runners, not a cost that matters.)
	var us := INF
	for batch in 5:
		var u := Time.get_ticks_usec()
		for i in 1000:
			hp.step(1.0 / 60.0, t.harlan)
		us = minf(us, float(Time.get_ticks_usec() - u) / 1000.0)
	check(us < 20.0, "a thousand idle steps cost %.3f us each (the best of five)" % us)
	check(men.size() >= 0, "")


func test_a_dispute_rises_and_a_word_settles_it() -> void:
	var men := _saloon()
	var ab := _pair(men)
	check(ab.size() == 2, "two men in the saloon with a friction (%s)" % [men])
	if ab.size() < 2:
		return
	StoryState.set_fact("nolaw.deputy", true)
	var hp: TownHappenings = t.folk.happen
	var heard := (t.folk.heard as Array).size()
	check(hp.start("dispute", ab), "it starts")
	var h: Dictionary = hp.running[0]
	check(t.folk.state[ab[0]] == &"called" and t.folk.state[ab[1]] == &"called", "both held from their day")
	check(not _said(heard, "happen." + String(h.over) + ".0").is_empty(), "the first words (%s)" % [_said(heard, "happen")])
	# Rising, nobody by: past its first stage, its lines with it.
	for i in int(60.0 * float(hp.d.dispute.rise_s) * 0.5):
		hp.step(1.0 / 60.0, t.harlan)
	check(hp.running.size() == 1 and float(h.heat) > 0.34, "rising (heat %.2f)" % float(h.heat))
	check(not _said(heard, "happen." + String(h.over) + ".1").is_empty(), "louder")
	# Harlan comes up and has a word (G).
	t.harlan.position = (h.at as Vector3) + Vector3(3.0, 0.0, 0.0)
	var witness: StringName = &""
	for id: StringName in men:
		if not ab.has(id):
			witness = id
	var before: Dictionary = t.folk.regard.opinions(witness) if witness != &"" else {}
	var his: Dictionary = t.folk.regard.opinions(ab[0])
	check(t.folk.shout_words(t.harlan).begins_with("That's enough"), "G's word is on it: %s" % t.folk.shout_words(t.harlan))
	t.folk.shouted(t.harlan)
	check(hp.running.is_empty(), "settled")
	check(t.folk.state[ab[0]] == &"in" and t.folk.state[ab[1]] == &"in", "back to their day")
	var r := _record(&"settled")
	check(not r.is_empty() and r.harlan, "the news: settled, the deputy in it (%s)" % r)
	if r.is_empty():
		return
	for id: StringName in ab:
		check(not t.folk.news.version_of(id, int(r.id)).is_empty(), "%s holds it" % id)
	var said: String = t.folk.news.line_of(ab[1], int(r.id))
	check(_clean(said), "%s tells it: %s" % [ab[1], said])
	var to_you: String = t.folk.news.line_of(ab[0], int(r.id), TownNews.HARLAN)
	check(_clean(to_you) and to_you.begins_with("You"), "to his face: %s" % to_you)
	if witness != &"" and not t.folk.news.version_of(witness, int(r.id)).is_empty():
		check(_clean(t.folk.news.line_of(witness, int(r.id))), "a man who saw it: %s" % t.folk.news.line_of(witness, int(r.id)))
		check(float(t.folk.regard.opinions(witness).respect) > float(before.respect), "respected for it")
	check(float(t.folk.regard.opinions(ab[0]).respect) > float(his.respect), "the man himself too")
	check(not _said(heard, "happen.settled").is_empty(), "one of them gives it up")
	var e: Dictionary = hp.history[-1]
	check(e.end == "settled" and e.by == "word" and e.harlan, "remembered: %s" % e)


func test_standing_between_settles_and_a_gun_cows() -> void:
	var men := _saloon()
	var ab := _pair(men)
	if ab.size() < 2:
		check(false, "a pair (%s)" % [men])
		return
	var hp: TownHappenings = t.folk.happen
	hp.start("dispute", ab)
	var h: Dictionary = hp.running[0]
	# Stood on their ground when it began (#2206), you're in the way, not between them: it goes on.
	t.harlan.position = h.at
	hp.step(1.0 / 60.0, t.harlan)
	check(hp.running.size() == 1, "it began where you stood: it doesn't end on its first step")
	t.harlan.position = (h.at as Vector3) + Vector3(3.0, 0.0, 0.0)
	hp.step(1.0 / 60.0, t.harlan)
	t.harlan.position = h.at
	hp.step(1.0 / 60.0, t.harlan)
	check(hp.running.is_empty() and hp.history[-1].end == "settled" and hp.history[-1].by == "between", "stepped between them: %s" % [hp.history])
	# Again, and his gun out within reach of it.
	t.folk.state[ab[0]] = &"in"
	t.folk.state[ab[1]] = &"in"
	var fear := float(t.folk.regard.opinions(ab[0]).fear)
	hp.start("dispute", ab)
	h = hp.running[0]
	t.harlan.position = (h.at as Vector3) + Vector3(5.0, 0.0, 0.0)
	Events.deed.emit(t.harlan, &"draw", null, t.harlan.position)
	hp.step(1.0 / 60.0, t.harlan)
	check(hp.running.is_empty() and hp.history[-1].end == "cowed", "cowed by the gun: %s" % [hp.history[-1]])
	check(not _record(&"cowed").is_empty(), "the news has it")
	check(float(t.folk.regard.opinions(ab[0]).fear) > fear, "he fears the deputy more")


func test_a_dispute_left_alone_ends_its_own_way() -> void:
	var men := _saloon()
	var ab := _pair(men)
	if ab.size() < 2:
		check(false, "a pair (%s)" % [men])
		return
	var hp: TownHappenings = t.folk.happen
	# One walks off: a quarrel, told.
	hp.d.dispute.end_odds = {"walk": 1.0}
	hp.start("dispute", ab)
	for i in int(60.0 * float(hp.d.dispute.rise_s) * 1.5):
		hp.step(1.0 / 60.0, t.harlan)
		if hp.running.is_empty():
			break
	check(hp.running.is_empty() and hp.history[-1].end == "walk" and not hp.history[-1].harlan, "it ran out: %s" % [hp.history])
	var r := _record(&"quarrel")
	check(not r.is_empty(), "news: they had words")
	if not r.is_empty():
		check(_clean(t.folk.news.line_of(ab[0], int(r.id))), "told: %s" % t.folk.news.line_of(ab[0], int(r.id)))
	# A shove, the deputy by (badge on, inside `look_m`, outside his word's reach): the town's fight, his window,
	# and looked away when he lets it go.
	StoryState.set_fact("nolaw.deputy", true)
	t.folk.state[ab[0]] = &"in"
	t.folk.state[ab[1]] = &"in"
	hp.d.dispute.end_odds = {"shove": 1.0}
	hp.start("dispute", ab)
	var h: Dictionary = hp.running[0]
	t.harlan.position = (h.at as Vector3) + Vector3(12.0, 0.0, 0.0)
	for i in int(60.0 * float(hp.d.dispute.rise_s) * 1.5):
		hp.step(1.0 / 60.0, t.harlan)
		if hp.running.is_empty():
			break
	check(hp.history[-1].end == "shove", "a shove: %s" % [hp.history[-1]])
	var f: Dictionary = t.folk.news.fight_of(ab[0], ab[1])
	check(not f.is_empty(), "the town's fight (TownNews.fight)")
	var law: TownLaw = t.folk.law
	check(law.windows().size() == 1, "the deputy's window (%s)" % [law.windows()])
	law.look_step(float(law.d.look_s) + 1.0)
	check(not _law(&"looked_away").is_empty(), "he looked away")


func _theft_pair(men: Array[StringName]) -> Array[StringName]:
	var hp: TownHappenings = t.folk.happen
	for a: StringName in men:
		if not hp._thief_like(t.folk._person(a)):
			continue
		for b: StringName in men:
			if a != b and String(t.folk.block_now(t.folk._person(b), t.folk.hour()).get("do", "")) == "drink":
				t._token(a).position = t._token(b).position + Vector3(0.8, 0.0, 0.0)
				return [a, b]
	return []


func test_a_theft_seen_is_arrested_and_jailed() -> void:
	var men := _saloon()
	var tb := _theft_pair(men)
	check(tb.size() == 2, "a light-fingered man and a man at the bar (%s)" % [men])
	if tb.size() < 2:
		return
	StoryState.set_fact("nolaw.deputy", true)
	var hp: TownHappenings = t.folk.happen
	hp.d.theft.notice = 1.0
	var thief: HumanBody = t._token(tb[0])
	var owner: HumanBody = t._token(tb[1])
	thief.set_meta(&"drunk", false)
	owner.set_meta(&"drunk", false)
	var heard := (t.folk.heard as Array).size()
	check(hp.start("theft", tb), "it starts")
	hp.step(1.0 / 60.0, t.harlan)  # (within reach: he takes it)
	var r := _record(&"theft")
	check(not r.is_empty() and r.who == tb[0] and r.whom == tb[1], "the news: %s took it off %s (%s)" % [tb[0], tb[1], r])
	if r.is_empty():
		return
	check(not t.folk.news.version_of(tb[1], int(r.id)).is_empty(), "the owner saw it and holds it")
	check(_clean(t.folk.news.line_of(tb[1], int(r.id))), "his: %s" % t.folk.news.line_of(tb[1], int(r.id)))
	check(not _said(heard, "happen.theft.cry").is_empty(), "he cries out (%s)" % [_said(heard, "happen")])
	check(bool(hp.open[0].known), "Harlan heard it: known")
	var owner_before: Dictionary = t.folk.regard.opinions(tb[1])
	# G at him: taken (the arrest answered), walked in.
	t.harlan.position = thief.position + Vector3(0.0, 0.0, 2.5)
	t.harlan.look_at(thief.position + Vector3.UP * 1.3)
	check(hp.thief_in_front(t.harlan) == thief, "G would take him")
	check(t.folk.shout_words(t.harlan).begins_with("You. Turn out"), "the word: %s" % t.folk.shout_words(t.harlan))
	t.folk.shouted(t.harlan)
	check(t.folk.law.taking(tb[0]), "taken, walked in")
	check(not _law(&"arrest").is_empty(), "the arrest is news")
	check(not _said(heard, "happen.theft.caught").is_empty(), "his word")
	# At the jail's door: in till nine the next morning.
	thief.position = t.folk.law.jail_door()
	t.harlan.position = thief.position + Vector3(2.0, 0.0, 0.0)  # (walked him there: lose him past `lead_lost_m` and he's let go)
	t.folk.law._tank_step(0.1, t.harlan)
	var e: Dictionary = t.folk.law.kept.get(String(tb[0]), {})
	check(e.get("why") == "theft" and e.has("until"), "on the book for theft, with his hour: %s" % e)
	check(not _law(&"jailed").is_empty(), "jailed is news")
	check(float(t.folk.regard.opinions(tb[1]).trust) > float(owner_before.trust), "the owner trusts the deputy more")
	check(hp.history[-1].end == "jailed" and int(hp.thieves[String(tb[0])].jailed) == 1, "remembered: %s" % [hp.history[-1]])
	check(not hp.bold_thieves().has(tb[0]), "not bolder for it")
	t.set_clock(3, 9.5)
	t.place_all()
	check(not t.folk.law.kept.has(String(tb[0])), "out by half nine")


func test_a_thief_let_go_is_bolder() -> void:
	var men := _saloon()
	var tb := _theft_pair(men)
	if tb.size() < 2:
		check(false, "a thief and a man at the bar (%s)" % [men])
		return
	StoryState.set_fact("nolaw.deputy", true)
	var hp: TownHappenings = t.folk.happen
	var thief: HumanBody = t._token(tb[0])
	hp.took(thief, t._token(tb[1]), "two dollars", t.harlan)
	hp.open[0].known = true
	var owner_before: Dictionary = t.folk.regard.opinions(tb[1])
	var his := float(t.folk.regard.opinions(tb[0]).liking)
	check(hp.take(thief, t.harlan), "taken")
	var heard := (t.folk.heard as Array).size()
	# A quick second G holds him (playtest 2026-12-10); only after `hold_s` does G let him go.
	check(t.folk.shout_words(t.harlan).begins_with("Walk"), "a quick G again holds him: %s" % t.folk.shout_words(t.harlan))
	t.folk.shouted(t.harlan)
	check(t.folk.law.taking(tb[0]), "still led")
	hp._t += 3.5
	check(t.folk.shout_words(t.harlan).begins_with("Walk"), "after it, he asks first (#2292)")
	t.folk.shouted(t.harlan)
	check(t.folk.law.taking(tb[0]), "still led, and the screen says what G does")
	check(t.folk.shout_words(t.harlan).begins_with("Go on"), "G again lets him go: %s" % t.folk.shout_words(t.harlan))
	t.folk.shouted(t.harlan)
	check(not t.folk.law.taking(tb[0]) and t.folk.state[tb[0]] == &"in", "free, back to his day")
	check(not _law(&"let_go").is_empty(), "let go is news")
	check(float(t.folk.regard.opinions(tb[1]).trust) < float(owner_before.trust), "the owner trusts the deputy less")
	check(float(t.folk.regard.opinions(tb[0]).liking) > his - 0.4, "the thief's own (%.2f -> %.2f)" % [his, float(t.folk.regard.opinions(tb[0]).liking)])
	check(not _said(heard, "happen.theft.let_go").is_empty(), "his word")
	check(hp.bold_thieves().has(tb[0]), "bolder for it")
	check(hp.history[-1].end == "let_go", "remembered")
	# The next days plan him again, more often than a plain theft.
	var n := 0
	for day in range(3, 23):
		hp.due.clear()
		if hp.plan(day).any(func(x: Dictionary) -> bool: return x.kind == "theft"):
			n += 1
	check(n >= 12, "a theft planned most days after (%d of 20)" % n)
	var c := hp._cast_theft()
	check(c.is_empty() or c.thief == tb[0], "and he's the one cast: %s" % c)
	# Saved and back.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(hp.to_dict()))
	hp.thieves.clear()
	hp.from_dict(saved)
	check(hp.bold_thieves().has(tb[0]), "the tally comes back from a save")


func test_a_theft_unseen_is_found_out_and_told() -> void:
	var men := _saloon()
	var tb := _theft_pair(men)
	if tb.size() < 2:
		check(false, "a thief and a man at the bar (%s)" % [men])
		return
	var hp: TownHappenings = t.folk.happen
	hp.d.theft.notice = 0.0
	t.harlan.position = (t.you.pos as Vector3) + Vector3(0.0, 0.0, 40.0)
	t.you = {"area": "away:none", "pos": t.harlan.position, "indoors": true, "away": true}
	var r := hp.took(t._token(tb[0]), t._token(tb[1]), "a watch", t.harlan)
	check(t.folk.news.version_of(tb[1], int(r.id)).is_empty(), "his back was turned: the owner doesn't hold it")
	check(not bool(hp.open[0].known), "Harlan doesn't know")
	var heard := (t.folk.heard as Array).size()
	hp.open[0].missed_at = t.folk._abs_hours() - 0.01
	hp._open_step(t.harlan)
	var v: Dictionary = t.folk.news.version_of(tb[1], int(r.id))
	check(not v.is_empty() and v.who == &"", "he finds it gone, nobody's name on it")
	var said: String = t.folk.news.line_of(tb[1], int(r.id))
	check(_clean(said) and said.begins_with("Somebody"), "his: %s" % said)
	check(not _said(heard, "happen.theft.missed").is_empty(), "he says so")
	# Harlan comes by him: told.
	t.you = (t.areas["hall:saloon"] as Dictionary).duplicate()
	t.harlan.position = t._token(tb[1]).position + Vector3(1.5, 0.0, 0.0)
	hp._open_step(t.harlan)
	check(bool(hp.open[0].known), "known now")
	check(not _said(heard, "happen.theft.tell").is_empty(), "told, by the man robbed or one who saw it (%s)" % [_said(heard, "happen")])


func test_the_deputy_who_looks_away_from_a_theft() -> void:
	var men := _saloon()
	var tb := _theft_pair(men)
	if tb.size() < 2:
		check(false, "a thief and a man at the bar (%s)" % [men])
		return
	StoryState.set_fact("nolaw.deputy", true)
	var hp: TownHappenings = t.folk.happen
	t.harlan.position = t._token(tb[1]).position + Vector3(6.0, 0.0, 0.0)
	var r := hp.took(t._token(tb[0]), t._token(tb[1]), "a purse", t.harlan)
	var law: TownLaw = t.folk.law
	check(law.windows().size() == 1 and int(law.windows()[0].rid) == int(r.id), "his window on the theft")
	check(bool(hp.open[0].known), "he saw it: known")
	law.look_step(float(law.d.look_s) + 1.0)
	var la := _law(&"looked_away")
	check(not la.is_empty() and la.whom == tb[1], "looked away from %s's loss (%s)" % [tb[1], la])
	# The day turns with the thief untaken: he got away with it, and is bolder.
	t.set_clock(3, 12.0)
	t.place_all()
	hp.step(1.0 / 60.0, t.harlan)
	check(int(hp.thieves[String(tb[0])].got_away) == 1 and hp.bold_thieves().has(tb[0]), "got away with it: %s" % [hp.thieves])


func test_the_next_day_the_town_tells_it() -> void:
	var men := _saloon()
	var ab := _pair(men)
	if ab.size() < 2:
		check(false, "a pair (%s)" % [men])
		return
	StoryState.set_fact("nolaw.deputy", true)
	var hp: TownHappenings = t.folk.happen
	hp.start("dispute", ab)
	t.harlan.position = (hp.running[0].at as Vector3) + Vector3(2.0, 0.0, 0.0)
	t.folk.shouted(t.harlan)
	var r := _record(&"settled")
	if r.is_empty():
		check(false, "settled")
		return
	var holders: Array = []
	for id: StringName in t.folk.news.versions:
		if not t.folk.news.version_of(id, int(r.id)).is_empty():
			holders.append(id)
	t.folk.news.overnight()
	t.set_clock(3, 10.0)
	t.place_all()
	var still := 0
	for id: StringName in holders:
		var said: String = t.folk.news.line_of(id, int(r.id))
		if said != "":
			still += 1
			check(_clean(said), "%s the next day: %s" % [id, said])
	check(still >= 2, "the men who saw it still tell it the next day (%d of %d)" % [still, holders.size()])
	check(hp.history.any(func(e: Dictionary) -> bool: return e.end == "settled" and e.day == 2), "the day's history keeps it")
