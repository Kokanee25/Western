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
		st._still_between(a, b, me)
		return t.folk.happen.trouble._harlan_answers(h, [a], st.d.answers, 0.05, me, b.global_position, a.global_position)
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
	st.h = {}


func test_every_line_is_there() -> void:
	var st := {"unpaid": 0, "place": 0, "pester": 0, "shove": 0}
	for what: String in st:
		for k: String in ["0", "1", "2", "them.0", "them.1", "ask", "done"]:
			check(not TownScript.words("strangers.%s.%s" % [what, k]).is_empty(), "strangers.%s.%s has words" % [what, k])
	for k: String in ["drink", "laughs", "goes", "done", "wont", "comes", "left_him"]:
		check(not TownScript.words("strangers." + k).is_empty(), "strangers.%s has words" % k)
	for v: StringName in TownNews.WHOLE_TOWN + [&"strangers_in", &"strangers_unpaid", &"strangers_place"]:
		check(not TownScript.words("news.happen.%s" % v).is_empty() and not TownScript.words("news.happen.%s.nobody" % v).is_empty(), "news.happen.%s" % v)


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
