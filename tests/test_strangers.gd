extends TestCase
## Strangers in town (#2279, TownStrangers), its rules on the social lab's town (no bodies of theirs: those are
## test_strangers_valley.gd's):
## - the evening drawn from the run's seed: the same whenever it's asked, at most one a town week, never a Saturday or a
##   payday, never before `day.first`; two or three men, one their leader;
## - slept through, or the clock jumped over it, the visit has been: who was in the saloon tells it, the whole town has it
##   by morning, the doctor speaks of it, and it isn't had again after a save and a load;
## - under a story night (No Law's murder still to come) nobody comes;
## - nobody has their names; they warn a man off for a shove and never draw for it, and fight if shot at;
## - what they've seen of the deputy tonight makes them likelier to go;
## - they moving round him isn't his stepping between them;
## - past the shove (#2286): the money or a man's pocket by the leader's way; every cent followed; the dead don't ride
##   again; a man who had a gun on somebody is cause enough for the deputy's; a gun fired in town is a fine;
## - a gun out in the house has no cause in men who're only drinking; it has once they've leaned on someone.

const Run := preload("res://experiments/social_lab/lab_run.gd")

var t: RefCounted


func after_each() -> void:
	StoryState.clear()
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


## A run whose first week has a visit on a day after the 3rd, the clock at five in the evening of it.
func _town() -> Dictionary:
	var x := {}
	var s := 1
	while x.is_empty() or int(x.day) < 4:
		s += 1
		x = TownStrangers.draw(s, 0, TownStrangers.load_data())
	t = Run.make(s, self)
	StoryState.set_fact("nolaw.murder", "done")
	StoryState.set_fact("nolaw.morning", true)
	StoryState.set_fact("nolaw.deputy", true)
	StoryState.when["nolaw.deputy"] = [1, 0.0]
	t.set_clock(int(x.day), 17.0)
	t.place_all()
	(t.folk.happen as TownHappenings).strangers.step(1.0, t.harlan)
	return x


func _wake(day: int, h := 6.5) -> void:
	t.set_clock(day, h)
	t.place_all()
	(t.folk.happen as TownHappenings).stand_aside("hours")


func test_the_evening_is_drawn_from_the_run() -> void:
	var d := TownStrangers.load_data()
	var came := 0
	var threes := 0
	for s in 300:
		for w in 4:
			var x := TownStrangers.draw(s, w, d)
			if str(x) != str(TownStrangers.draw(s, w, d)):
				check(false, "run %d, week %d: drawn twice, two answers" % [s, w])
			if x.is_empty():
				continue
			came += 1
			threes += 1 if x.men.size() == 3 else 0
			if TownStrangers.week_of(int(x.day)) != w or Calendar.weekday(int(x.day)) == 6 or Calendar.is_payday(int(x.day)) or int(x.day) < int(d.day.first):
				check(false, "run %d, week %d: on day %d (%s)" % [s, w, x.day, Calendar.weekday_name(int(x.day))])
			if float(x.h) < float(d.day.from) or float(x.h) > float(d.day.to) or not x.men.size() in [2, 3] \
					or x.men.filter(func(id: String) -> bool: return d.men[id].role == "leader").size() != 1:
				check(false, "run %d, week %d: %s" % [s, w, x])
	check(came > 800 and came < 1100, "most weeks have one, not all (%d of 1200)" % came)
	check(threes > came / 3 and threes < came, "sometimes three of them, sometimes two (%d of %d)" % [threes, came])


func test_slept_through_it_has_still_been() -> void:
	var x := _town()
	var st: TownStrangers = t.folk.happen.strangers
	_wake(int(x.day) + 1)
	check(st.had.get(0, "") == "ran" and st.visit.is_empty(), "it's been, and it ran (%s)" % [st.had])
	var news: TownNews = t.folk.news
	var recs := news.records.filter(func(r: Dictionary) -> bool: return r.get("happen", &"") == &"strangers_ran")
	check(recs.size() == 1, "one evening, one story (%d)" % recs.size())
	if recs.is_empty():
		return
	var rid := int(recs[0].id)
	check(int(recs[0].day) == int(x.day), "on its own day (%d, %d)" % [recs[0].day, x.day])
	var bar := news.version_of(&"barkeep", rid)
	check(bar.get("how", &"") == &"saw", "the barkeep saw it (%s)" % [bar])
	var told := news._town().filter(func(id: StringName) -> bool: return not news.version_of(id, rid).is_empty())
	check(told.size() == news._town().size(), "all the town has it by the morning (%d of %d)" % [told.size(), news._town().size()])
	var line := news.line_of(&"barkeep", rid, TownNews.HARLAN)
	check("men" in line and "last night" in line and not "{" in line, "he tells it: %s" % line)
	check(t.folk.badge.job._remark_of(rid, news.version_of(&"doctor", rid)) == "strangers_ran", "the doctor would speak of it")
	# Saved and loaded: not had over again.
	var kept := bytes_to_var(var_to_bytes(t.folk.happen.to_dict())) as Dictionary
	st.had.clear()
	t.folk.happen.from_dict(kept)
	st.plan(int(x.day))
	check(st.had.has(0) and st.visit.is_empty(), "the week's is had, after a load too (%s)" % [st.had])


func test_none_under_the_murder_s_night() -> void:
	var x := _town()
	StoryState.clear("nolaw.murder")
	t.folk._murder_data = {"earliest": 20.0, "until": 2.0}
	_wake(int(x.day) + 1)
	check(t.folk.happen.strangers.had.get(0, "") == "missed", "nobody came with the murder still to be (%s)" % [t.folk.happen.strangers.had])
	check(not t.folk.news.records.any(func(r: Dictionary) -> bool: return r.get("happen", &"") == &"strangers_ran"), "and nobody tells of it")


func test_nobody_has_their_names() -> void:
	_town()
	var news: TownNews = t.folk.news
	for id: String in t.folk.happen.strangers.d.men:
		if not id.begins_with("stranger_"):
			continue
		check(news.name_of(StringName(id)) == "one of them that rode in", "%s is nobody's acquaintance (%s)" % [id, news.name_of(StringName(id))])
		var c: Dictionary = t.folk.happen.strangers.card(StringName(id))
		check(c.name != "" and c.from != "" and c.who != "", "%s has his card (P25)" % id)
		check(ResourceLoader.exists("res://assets/people/%s.glb" % c.model), "%s's body is in the game (%s)" % [id, c.model])


func test_they_warn_and_dont_draw_for_a_shove() -> void:
	var me := HumanBody.new()
	var you := HumanBody.new()
	var r := Relations.new(me, 0.9)
	r.most = Relations.Stance.WARNING
	for i in 600:
		if i % 60 == 0:
			r.perceive(you, &"shove", me)
		r.tick(1.0 / 60.0)
	check(r.stance(you) == Relations.Stance.WARNING, "ten shoves: a warning and no more (%d)" % r.stance(you))
	r.provoke(you)
	r.tick(1.0 / 60.0)
	check(r.stance(you) == Relations.Stance.FIGHT, "shot at, he fights (%d)" % r.stance(you))
	me.free()
	you.free()


func test_what_they_have_seen_of_you_sends_them_sooner() -> void:
	_town()
	var hp: TownHappenings = t.folk.happen
	var st := hp.strangers
	st.visit = st._fresh({"day": 4, "h": 19.0, "men": ["stranger_harve", "stranger_lon"]})
	var goes := func() -> int:
		var n := 0
		for i in 100:
			if hp.trouble.answer_of(hp.trouble.mind_of(&"stranger_harve", {}), &"order", false, float(i) / 100.0, hp.d.word.mind) in ["backs_off", "mouths_goes"]:
				n += 1
		return n
	var before: int = goes.call()
	st.visit.stops = 2
	st.visit.taken = ["stranger_lon"]
	var after: int = goes.call()
	check(before > 5 and before < 95, "the first time it might go either way (%d of 100 he goes)" % before)
	check(after > before + 20, "stopped twice and one of them taken, he goes sooner (%d, then %d)" % [before, after])
	check(hp.trouble.temper_of(&"stranger_lon") > hp.trouble.temper_of(&"stranger_harve"), "the hothead's hotter than the leader")


## They come round him (the barkeep down his bar) and he hasn't stirred: that's no stand. A step off and in between is.
func test_only_your_own_step_puts_you_between() -> void:
	_town()
	var st: TownStrangers = t.folk.happen.strangers
	var men: Array = t.folk.people.keys().map(func(id: StringName) -> HumanBody: return t.folk.folk_man(id)).filter(func(m: HumanBody) -> bool: return m != null)
	if not check(men.size() >= 2, "two men to stand (%d)" % men.size()):
		return
	var a: HumanBody = men[0]
	var b: HumanBody = men[1]
	var me: Node3D = t.harlan
	var at := a.global_position
	var h := {"stayed": false, "gesture": HeadGesture.new(), "heat": 0.0, "w": b.person_id, "a": a.person_id}
	var said := func() -> String:
		st.h = h
		return st._answered(0.05, a, b, me)
	b.global_position = at + Vector3(2.0, 0, 0)
	me.global_position = at + Vector3(4.0, 0, 0)
	check(said.call() == "", "off to the side of them, he's nothing")
	b.global_position = at + Vector3(8.0, 0, 0)
	check(said.call() == "", "the one's moved past him: he's done nothing")
	check(said.call() == "", "nor by standing on there")
	me.global_position = at + Vector3(4.0, 0, 3.0)
	check(said.call() == "", "a step off")
	me.global_position = at + Vector3(4.0, 0, 0)
	check(said.call() == "between", "and in between them: that's a stand")
	# They edge round him a hand's breadth at a time, and he's not moved.
	me.global_position = at + Vector3(2.0, 0, 1.6)
	b.global_position = at + Vector3(4.0, 0, 0)
	said.call()
	for i in 40:
		said.call()
	var stands := 0
	for i in 40:
		a.global_position = at + Vector3(0, 0, 0.04 * i)
		b.global_position = at + Vector3(4.0, 0, 0.04 * i)
		stands += 1 if said.call() != "" else 0
	check(stands == 0, "they edging till he's between them isn't his doing (%d)" % stands)
	a.global_position = at
	st.h = {}


func test_every_line_is_there() -> void:
	for what: String in ["unpaid", "place", "pester", "shove", "beat", "till", "holdup", "guns"]:
		for k: String in ["0", "1", "2", "them.0", "them.1", "ask", "done"]:
			check(not TownScript.words("strangers.%s.%s" % [what, k]).is_empty(), "strangers.%s.%s has words" % [what, k])
	for k: String in ["drink", "laughs", "goes", "done", "wont", "comes", "left_him", "pays", "gun.nothing", "guns.shot", "guns.goes", "guns.wont", "guns.turns"]:
		check(not TownScript.words("strangers." + k).is_empty(), "strangers.%s has words" % k)
	for v: StringName in TownNews.WHOLE_TOWN + [&"strangers_in", &"strangers_unpaid", &"strangers_place", &"strangers_gun_on"]:
		check(not TownScript.words("news.happen.%s" % v).is_empty() and not TownScript.words("news.happen.%s.nobody" % v).is_empty(), "news.happen.%s" % v)
	for v: StringName in TownDeputy.ROUGH:
		check(not TownScript.words("deputy.heard.%s" % v).is_empty(), "the doctor has a word on %s" % v)


## Found by test_manners_valley.gd the night they came: a gun out all evening, and the barkeep let it be.
func test_men_drinking_are_no_cause_for_a_gun_out() -> void:
	_town()
	var hp := t.folk.happen as TownHappenings
	var m := t.folk.manners as TownManners
	var h := {"kind": "strangers", "phase": "drink", "at": (t.harlan as Node3D).global_position}
	hp.running = [h]
	check(not m._gun_has_cause(t.harlan), "they're at their drinks: put it up")
	for phase: String in ["lean", "gap"]:
		h.phase = phase
		check(m._gun_has_cause(t.harlan), "they've started on someone (%s): the house lets it be" % phase)
	hp.running = []


# --- Past the shove (#2286, StrangersGuns) ----------------------------------------------------------------------------

func test_the_money_goes_by_the_leaders_way() -> void:
	_town()
	var st: TownStrangers = t.folk.happen.strangers
	for id: String in ["stranger_harve", "stranger_virgil"]:
		st.visit = st._fresh({"day": 4, "h": 19.0, "men": [id, "stranger_lon"]})
		var way := String(st.card(StringName(id)).takes)
		check(st.rough.choices(["till", "holdup"])[0] == way and st.rough.choices(["till", "holdup"]).size() == 2, "%s: %s first, the other if it can't be (%s)" % [id, way, st.rough.choices(["till", "holdup"])])
	check(st.rough.choices("beat") == ["beat"], "a place with one in it is that")


func _all_cents() -> int:
	var n := 0
	for v: Variant in (t.folk.happen as TownHappenings).money.cents.values():
		n += int(v)
	return n


func test_every_cent_of_it_is_followed() -> void:
	_town()
	var hp: TownHappenings = t.folk.happen
	var st := hp.strangers
	for id: StringName in t.folk.people:
		hp.money.cents[id] = hp.money.has(id)
	var before := _all_cents()
	var house := hp.money.has(&"barkeep")
	var his := hp.money.has(&"miner")
	st.visit = st._fresh({"day": 4, "h": 19.0, "men": ["stranger_harve", "stranger_lon"]})
	st.rough.arrives(&"stranger_harve")
	st.rough.arrives(&"stranger_lon")
	var came := int(st.card(&"stranger_harve").pocket_c) + int(st.card(&"stranger_lon").pocket_c)
	check(_all_cents() == before + came, "what they rode in with is on top (%d, %d)" % [_all_cents(), before + came])
	check(st.rough.rob(&"stranger_harve", &"barkeep", "till") == house and hp.money.has(&"barkeep") == 0, "all the till")
	check(st.rough.rob(&"stranger_lon", &"miner", "holdup") == his, "all his pocket")
	check(_all_cents() == before + came, "nothing's made or lost by it")
	# One's taken, and hands it back; the other rides off with his.
	st.visit["tab"] = {"by": "stranger_harve", "to": "barkeep", "cents": 150}
	check(st.rough.give_back(&"stranger_harve", true) == house, "the till comes back")
	check(hp.money.has(&"barkeep") == house + 150 and not st.visit.has("tab"), "and the bottle's paid out of his own (%d)" % hp.money.has(&"barkeep"))
	st.rough.rides_off(&"stranger_lon")
	check(_all_cents() == before + 150 - his, "the town's short what rode off, and up a bottle (%d, %d)" % [_all_cents(), before + 150 - his])
	check(st.rough.give_back(&"stranger_harve", true) == 0, "and it's given back once")


func test_slept_through_the_till_s_gone_and_told() -> void:
	var x := _town()
	var hp: TownHappenings = t.folk.happen
	var had := hp.money.has(&"barkeep")
	_wake(int(x.day) + 1)
	var recs: Array = t.folk.news.records.filter(func(r: Dictionary) -> bool: return r.get("happen", &"") == &"strangers_till")
	check(recs.size() == 1, "the till's told of once (%d)" % recs.size())
	check(hp.money.log.any(func(e: Array) -> bool: return e[0] == "till" and int(e[3]) >= had), "and it's gone out of the barkeep's money (%s)" % [hp.money.log])
	check(not hp.money.cents.keys().any(func(id: Variant) -> bool: return TownStrangers.is_one(StringName(id))), "with them, out of the town")
	if recs.is_empty():
		return
	var rid := int(recs[0].id)
	check(t.folk.badge.job._remark_of(rid, t.folk.news.version_of(&"barkeep", rid)) == "strangers_till", "the doctor will have a word on it")
	check(not t.folk.news.records.any(func(r: Dictionary) -> bool: return r.get("happen", &"") in [&"strangers_beat", &"strangers_guns"]), "nobody's said to be beaten who isn't marked")


func test_the_dead_dont_ride_again() -> void:
	_town()
	var st: TownStrangers = t.folk.happen.strangers
	var x := {"day": 4, "h": 19.0, "men": ["stranger_harve", "stranger_lon", "stranger_newt"]}
	check(st.rough.living(x).men == x.men, "all living: as drawn")
	st.rough.dead = {&"stranger_lon": 4}
	check(st.rough.living(x).men == ["stranger_harve", "stranger_cullen", "stranger_newt"], "another of his kind for him (%s)" % [st.rough.living(x)])
	st.rough.dead[&"stranger_newt"] = 4
	check(st.rough.living(x).men == ["stranger_harve", "stranger_cullen"], "nobody for the young one (%s)" % [st.rough.living(x)])
	st.rough.dead.merge({&"stranger_harve": 4, &"stranger_virgil": 4, &"stranger_cullen": 4})
	check(st.rough.living(x).is_empty(), "nobody left to come")
	st.rough.dead = {&"stranger_lon": 4}
	var kept := bytes_to_var(var_to_bytes(st.to_dict())) as Dictionary
	st.rough.dead = {}
	st.from_dict(kept)
	check(st.rough.dead == {&"stranger_lon": 4}, "through a save and a load (%s)" % [st.rough.dead])


func test_a_man_who_had_a_gun_on_somebody_is_fair_game() -> void:
	_town()
	var news: TownNews = t.folk.news
	var at: Vector3 = (t.harlan as Node3D).global_position
	var mk := func(verb: StringName) -> int:
		return int(news.happen(verb, null, t.folk.folk_man(&"miner"), at, "", [t.folk.folk_man(&"barkeep")], []).id)
	var shot := {"who": TownNews.HARLAN, "whom": &"stranger_harve"}
	var held: int = mk.call(&"strangers_gun_on")
	var v := news.version_of(&"barkeep", held)
	if not check(not v.is_empty(), "the barkeep saw it"):
		return
	v["who"] = &"stranger_harve"
	var other: int = mk.call(&"strangers_place")
	var o := news.version_of(&"barkeep", other)
	o.merge(shot, true)
	check(news.had_cause(&"barkeep", other), "he'd had a gun on the miner: the deputy had cause")
	o["whom"] = &"stranger_lon"
	check(news.had_cause(&"barkeep", other), "nor does anybody ask which of them it was, that night")
	news.record(held)["day"] = int(news.record(other).day) - 1
	check(not news.had_cause(&"barkeep", other), "another night's is that man's alone")
	o["whom"] = &"stranger_harve"
	check(news.had_cause(&"barkeep", other), "and his it stays")
	v["happen"] = &"strangers_place"
	check(not news.had_cause(&"barkeep", other), "for his place at the bar: none")


## Sent off, and it comes to shooting on the way out: the doctor doesn't say there was nobody to sew up.
func test_sent_off_and_shot_at_is_told_as_a_fight() -> void:
	_town()
	var st: TownStrangers = t.folk.happen.strangers
	var news: TownNews = t.folk.news
	st.visit = st._fresh({"day": 4, "h": 19.0, "men": ["stranger_harve", "stranger_lon"]})
	st.visit["why"] = "out"
	var r := news.happen(&"strangers_out", null, null, (t.harlan as Node3D).global_position, "two men", [t.folk.folk_man(&"barkeep"), t.folk.folk_man(&"doctor")], [], t.harlan)
	var job: TownDeputy = t.folk.badge.job
	job.listen()
	check(job.remarks.values().has("strangers_out"), "the doctor's heard they were sent off %s" % [job.remarks])
	check(t.folk.badge.job._remark_of(int(r.id), news.version_of(&"barkeep", int(r.id))) == "strangers_out", "sent off, that's what's said")
	st._told_over(true, &"stranger_harve")
	check(t.folk.badge.job._remark_of(int(r.id), news.version_of(&"barkeep", int(r.id))) == "strangers_fight", "then shot at, it's that")
	job.listen()
	check(job.remarks.values() == ["strangers_fight"], "and he's to say that, not that there was nobody to sew up %s" % [job.remarks])
	var you := news.line_of(&"barkeep", int(r.id), TownNews.HARLAN)
	check("shooting" in you, "to his face too: %s" % you)


## It came to a fight nobody but them and a townsman was in: asked and never moved, that's told as well; away, it can't be;
## in it himself, it isn't.
func test_a_fight_he_stood_and_watched_says_so() -> void:
	_town()
	var st: TownStrangers = t.folk.happen.strangers
	var news: TownNews = t.folk.news
	var said := func(stood: int, stops: int, his: bool) -> Array:
		st.visit = st._fresh({"day": 4, "h": 19.0, "men": ["stranger_harve", "stranger_lon"]})
		st.visit.merge({"stood": stood, "stops": stops, "by_harlan": his, "shots": 3}, true)
		st.men = {&"stranger_harve": t.folk.folk_man(&"drifter")}  # (any body does for where it was)
		var had := news.records.size()
		st._tell_evening("fight")
		st.men = {}
		return news.records.slice(had).map(func(r: Dictionary) -> String: return String(r.get("happen", "")))
	check(said.call(4, 0, false) == ["strangers_fight", "strangers_watched"], "asked, he stood there")
	check(said.call(0, 0, false) == ["strangers_fight"], "away from it, nobody says he watched")
	check(said.call(4, 0, true) == ["strangers_fight"], "in the fight himself, nobody says he never moved")
	check(said.call(4, 1, false) == ["strangers_fight"], "he'd told them once: not that he never moved")
	st.visit = st._fresh({"day": 4, "h": 19.0, "men": ["stranger_harve", "stranger_lon"]})
	st.visit.merge({"stood": 4, "fought": true}, true)
	check(st._how() == &"strangers_beaten", "at fists with them and beaten: not that he never moved (#2292)")
	check(TownDeputy.AGAINST.find("strangers_watched") < TownDeputy.AGAINST.find("strangers_till"), "and it's the first the doctor has to say")


func test_a_gun_fired_in_town_is_a_fine() -> void:
	_town()
	var fines: TownFines = t.folk.badge.job.fines
	var hp: TownHappenings = t.folk.happen
	StoryState.set_fact("nolaw.deputy", true)
	fines.offence(&"miner", "gun")
	check(fines.shots.has(&"miner") and not fines.offences.has(&"miner"), "it's its own offence")
	check(fines._cents(TownFines.GUN) == 500 and fines._cents(TownFines.FINE) == 300, "five dollars, and three for a fight")
	check("$5" in fines.reply_text(TownFines.GUN) or "five" in fines.reply_text(TownFines.GUN).to_lower(), "and he says so: %s" % fines.reply_text(TownFines.GUN))
	fines.offence(&"stranger_lon", "gun")
	hp.strangers.visit = hp.strangers._fresh({"day": 4, "h": 19.0, "men": ["stranger_harve", "stranger_lon"]})
	hp.strangers.visit.phase = "in"
	check(not fines._open_to(&"stranger_lon"), "in the middle of it, T is a word to them")
	hp.strangers.visit.phase = "going"
	check(fines._open_to(&"stranger_lon"), "on their way out it can be the fine")
	hp.strangers.visit = {}
	fines.shots[&"stranger_lon"] = t.folk.town_day()
	fines.look()
	check(not fines.shots.has(&"stranger_lon"), "gone, there's nobody to ask")
