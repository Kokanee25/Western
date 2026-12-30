extends TestCase
## The law's verbs (#1433, docs/briefs/law-verbs.md; TownLaw): an arrest gets an answer. Run on the
## social lab's town (the game's ValleyFolk, TownNews, TownRegard, TownBarks on tokens, no bodies):
## - the news: a record `arrest`, who Harlan, whom the man, held by him and the men who saw it; told
##   only (0.35), or the whole town's overnight when the town holds him the shooter of a man (and the
##   day isn't made uneasy by it); a version with who dropped says `.nobody`, not a blank;
## - regard: those who saw it respect him more, the man arrested likes him less;
## - lines: the nearest witnesses say `react.arrest` (the shooter's line for a shooter);
## - a scene's arrest (an act's man) and one not by Harlan are left alone.
## Merge 4: a townsmen's fight is news; the deputy by it with the badge on who leaves it `look_s` looked away
## (the news, regard, a witness's line); a shout or stepping between answers it.

const Run := preload("res://experiments/social_lab/lab_run.gd")

var t: RefCounted


func after_each() -> void:
	StoryState.clear("nolaw.deputy")  # (look away's tests wear the badge)
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


## The lab's town at 11 on day 3, an ordinary Monday (day 2 is a Sunday, the men at church or home, #1832),
## Harlan at the out-of-doors area with the most men in it. Returns them.
func _town() -> Array[StringName]:
	t = Run.make(7, self)
	t.set_clock(3, 11.0)
	t.place_all()
	var best := ""
	var best_n := 0
	for a: String in t.areas:
		var men: Array[StringName] = t.in_area(a, false)
		if men.size() > best_n and not bool((t.areas[a] as Dictionary).get("indoors", false)):
			best_n = men.size()
			best = a
	t.you = (t.areas[best] as Dictionary).duplicate()
	t.harlan.position = t.you.pos
	var men: Array[StringName] = t.in_area(best, false)
	men.erase(TownDrunk.ID)
	return men


func _law_record() -> Dictionary:
	for i in range(t.folk.news.records.size() - 1, -1, -1):
		var r: Dictionary = t.folk.news.records[i]
		if r.get("law", &"") == &"arrest":
			return r
	return {}


func test_an_arrest_is_answered() -> void:
	var men := _town()
	check(men.size() >= 3, "men about to see it (%d)" % men.size())
	if men.size() < 3:
		return
	var whom: StringName = men[0]
	var a_witness: StringName = men[1]
	var before: Dictionary = t.folk.regard.opinions(a_witness)
	var his: Dictionary = t.folk.regard.opinions(whom)
	var heard := (t.folk.heard as Array).size()
	Events.person_arrested.emit(t._token(whom), t.harlan)
	var r := _law_record()
	check(not r.is_empty(), "a record of the arrest")
	if r.is_empty():
		return
	check(r.who == TownNews.HARLAN and r.whom == whom, "who Harlan, whom %s (%s, %s)" % [whom, r.who, r.whom])
	var v: Dictionary = t.folk.news.version_of(whom, int(r.id))
	check(not v.is_empty(), "the man arrested holds it")
	var holders := 0
	for id: StringName in men:
		if not t.folk.news.version_of(id, int(r.id)).is_empty():
			holders += 1
	check(holders >= 3, "the men who saw it hold it (%d of %d)" % [holders, men.size()])
	check(is_equal_approx(TownNews.size_of(v), 0.35), "a plain arrest is told on, not the whole town's (%.2f)" % TownNews.size_of(v))
	var after: Dictionary = t.folk.regard.opinions(a_witness)
	check(float(after.respect) > float(before.respect), "a witness respects him more (%.3f -> %.3f)" % [before.respect, after.respect])
	check(float(t.folk.regard.opinions(whom).liking) < float(his.liking), "the man arrested likes him less")
	var lines: Array = (t.folk.heard as Array).slice(heard).filter(func(e: Array) -> bool: return String(e[1]).begins_with("react.arrest"))
	check(lines.size() >= 1 and lines.size() <= 2, "one or two witnesses say so (%d)" % lines.size())
	check(not lines.any(func(e: Array) -> bool: return StringName(String(e[0])) == whom), "not the man himself")
	var said: String = t.folk.news.line_of(a_witness, int(r.id))
	check(said != "" and not "  " in said, "a witness's version in words: %s" % said)


func test_a_shooter_arrested_is_the_town_s_news() -> void:
	var men := _town()
	if men.size() < 3:
		check(false, "men about")
		return
	var whom: StringName = men[0]
	# The town holds him the man who shot somebody (a witness's version of it).
	var s: Dictionary = t.folk.news._new_record(&"shooting", t.harlan.position)
	s.who = whom
	s.whom = &"drifter"
	s.day = -5  # (long ago: it doesn't make the day itself)
	var v: Dictionary = t.folk.news._version(men[1], s, &"saw")
	v.who = whom
	v.whom = &"drifter"
	v.down = true
	v.shots = 1
	t.folk.news.overnight()  # (the shooting is the town's)
	var heard := (t.folk.heard as Array).size()
	Events.person_arrested.emit(t._token(whom), t.harlan)
	var r := _law_record()
	check(bool(r.get("grave", false)), "the shooter's arrest is grave")
	var mine: Dictionary = t.folk.news.version_of(men[1], int(r.id))
	check(is_equal_approx(TownNews.size_of(mine), TownNews.LAW_GRAVE), "big enough to spread (%.2f)" % TownNews.size_of(mine))
	var lines: Array = (t.folk.heard as Array).slice(heard)
	check(lines.any(func(e: Array) -> bool: return String(e[1]) == "react.arrest.shooter"), "a witness says the shooter's line (%s)" % [lines])
	t.folk.news.overnight()
	var everyone := 0
	for id: StringName in t.day_folk:
		if not t.folk.news.version_of(id, int(r.id)).is_empty():
			everyone += 1
	check(everyone >= t.day_folk.size() - 2, "overnight the town holds it (%d of %d)" % [everyone, t.day_folk.size()])
	check(StoryState.get_fact("news.yesterday", "") == "", "an arrest doesn't make the day uneasy")


func test_told_without_who_says_somebody() -> void:
	var men := _town()
	if men.size() < 2:
		check(false, "men about")
		return
	Events.person_arrested.emit(t._token(men[0]), t.harlan)
	var r := _law_record()
	var v: Dictionary = t.folk.news.version_of(men[1], int(r.id))
	v.who = &""  # dropped in the telling (_go_wrong)
	var said: String = t.folk.news.line_of(men[1], int(r.id))
	check(said.begins_with("Somebody"), "the .nobody line, not a blank name: %s" % said)
	check(not "  " in said, "no blank slot: %s" % said)


func test_a_scene_s_arrest_and_another_s_are_left_alone() -> void:
	var men := _town()
	if men.size() < 2:
		check(false, "men about")
		return
	var n := (t.folk.news.records as Array).size()
	t.folk.news.story_men.append(men[0])  # an act's man (No Justice's Kett): the scene answers it
	Events.person_arrested.emit(t._token(men[0]), t.harlan)
	check((t.folk.news.records as Array).size() == n, "an act's man's arrest is the scene's")
	Events.person_arrested.emit(t._token(men[1]), t._token(men[0]))
	check((t.folk.news.records as Array).size() == n, "an arrest not by Harlan isn't his news")
	check((t.folk.law.log as Array).is_empty(), "nothing answered")


func test_the_barks_law_condition() -> void:
	check(TownBarks.holds({"on": "react.arrest", "law": "shooter"}, {"law": "shooter"}), "shooter holds")
	check(not TownBarks.holds({"on": "react.arrest", "law": "shooter"}, {"law": "man"}), "a man isn't a shooter")
	check(not TownBarks.holds({"on": "react.arrest", "law": "shooter"}, {}), "no law in ctx: never guess")
	check(TownBarks.holds({"on": "react.arrest", "law": ["shooter", "man"]}, {"law": "man"}), "a list")


# --- The jail and let go (#1433 merge 2) ---------------------------------------------------------------

func _record(verb: StringName) -> Dictionary:
	for i in range(t.folk.news.records.size() - 1, -1, -1):
		var r: Dictionary = t.folk.news.records[i]
		if r.get("law", &"") == verb:
			return r
	return {}


func test_a_man_put_in_the_jail_is_answered_and_kept() -> void:
	var men := _town()
	if men.size() < 3:
		check(false, "men about (%d)" % men.size())
		return
	var whom: StringName = men[0]
	var a_witness: StringName = men[1]
	var before: Dictionary = t.folk.regard.opinions(a_witness)
	var heard := (t.folk.heard as Array).size()
	var key: String = t.folk.law.jailed(t._token(whom), t.harlan)
	check(key == String(whom), "on the jail's book by his name (%s)" % key)
	var r := _record(&"jailed")
	check(not r.is_empty() and r.who == TownNews.HARLAN and r.whom == whom, "a record: Harlan put %s in the jail" % whom)
	if r.is_empty():
		return
	check(not t.folk.news.version_of(a_witness, int(r.id)).is_empty(), "a man who saw it holds it")
	var said: String = t.folk.news.line_of(a_witness, int(r.id))
	check(said != "" and not "  " in said, "his version in words: %s" % said)
	check(float(t.folk.regard.opinions(a_witness).respect) > float(before.respect), "a witness respects him more")
	var lines: Array = (t.folk.heard as Array).slice(heard).filter(func(e: Array) -> bool: return String(e[1]).begins_with("react.jailed"))
	check(lines.size() >= 1 and lines.size() <= 2, "one or two witnesses say so (%d)" % lines.size())
	var e: Dictionary = t.folk.law.kept.get(key, {})
	check(bool(e.get("folk", false)) and e.why == "man", "a townsman, kept: %s" % e)
	check(t.folk.state.get(whom) == &"out" and t.folk.book.rows.get(whom, {}).get("in") == &"jail", "out of the world, in the jail on the book")
	t.place_all()
	check(String(t.loc[whom].area) == "in:jail", "the lab's town keeps him there (%s)" % t.loc[whom].area)
	# Saved and back.
	var saved: Dictionary = t.folk.law.to_dict()
	t.folk.law.from_dict({})
	check(t.folk.law.kept.is_empty(), "(cleared)")
	t.folk.law.from_dict(JSON.parse_string(JSON.stringify(saved)))
	check(t.folk.law.kept.has(key), "the jail's book comes back from a save")


func test_let_go_is_answered_by_whom() -> void:
	var men := _town()
	if men.size() < 4:
		check(false, "men about (%d)" % men.size())
		return
	# A townsman jailed, then let go where he's kept: a witness likes it, the book's empty.
	var whom: StringName = men[0]
	var key: String = t.folk.law.jailed(t._token(whom), t.harlan)
	var before: Dictionary = t.folk.regard.opinions(men[1])
	var his_before := float(t.folk.regard.opinions(whom).liking)
	check(t.folk.law.let_go(key, t.harlan), "let go")
	check(t.folk.law.kept.is_empty(), "off the book")
	check(not t.folk.kept_out.has(whom), "his day his own again")
	var r := _record(&"let_go")
	check(not r.is_empty() and r.whom == whom, "a record: Harlan let %s go" % whom)
	check(not r.is_empty() and not t.folk.news.version_of(whom, int(r.id)).is_empty(), "he holds it, out of the world as he is")
	check(float(t.folk.regard.opinions(whom).liking) > his_before, "and likes Harlan for it")
	check(not t.folk.law.let_go(key, t.harlan), "not twice")
	# A man the town holds a shooter, let go: trust down.
	var shooter: StringName = men[2]
	var s: Dictionary = t.folk.news._new_record(&"shooting", t.harlan.position)
	s.who = shooter
	s.whom = &"drifter"
	s.day = -5
	var v: Dictionary = t.folk.news._version(men[3], s, &"saw")
	v.who = shooter
	v.whom = &"drifter"
	v.down = true
	v.shots = 1
	var k2: String = t.folk.law.jailed(t._token(shooter), t.harlan)
	check(t.folk.law.kept[k2].why == "shooter", "kept as the shooter")
	var trust_before := float(t.folk.regard.opinions(men[3]).trust)
	var heard := (t.folk.heard as Array).size()
	var tok: HumanBody = t._token(shooter)
	t.folk.law._cells[k2] = tok  # (as one in a cell, so it's where Harlan stands)
	t.folk.law.kept[k2].folk = false
	check(t.folk.law.let_go(k2, t.harlan), "the shooter let go")
	var r2 := _record(&"let_go")
	check(bool(r2.get("grave", false)), "a shooter let go is grave news")
	check(float(t.folk.regard.opinions(men[3]).trust) < trust_before, "it costs trust (%.3f -> %.3f)" % [trust_before, t.folk.regard.opinions(men[3]).trust])
	var lines: Array = (t.folk.heard as Array).slice(heard)
	check(lines.any(func(e: Array) -> bool: return String(e[1]) == "react.let_go.shooter"), "a witness says so (%s)" % [lines])
	check(float(before.liking) <= float(t.folk.regard.opinions(men[1]).liking), "a townsman let go is liked")


func test_a_scene_s_man_isn_t_jailed() -> void:
	var men := _town()
	if men.is_empty():
		check(false, "men about")
		return
	t.folk.news.story_men.append(men[0])
	check(t.folk.law.jailed(t._token(men[0]), t.harlan) == "", "an act's man is the scene's (No Justice's own jail)")
	check(t.folk.law.kept.is_empty(), "nothing kept")


func test_a_man_who_dies_in_the_cell_is_off_the_book() -> void:
	var men := _town()
	if men.is_empty():
		check(false, "men about")
		return
	# #1433 merge 5: the lab's kept townsman died of illness and was let go twenty days on (told it, dead).
	var whom: StringName = men[0]
	var key: String = t.folk.law.jailed(t._token(whom), t.harlan)
	check(t.folk.law.kept.has(key), "kept")
	t.die(whom, &"illness")
	check(not t.folk.law.kept.has(key), "a dead man is off the jail's book")
	check(not t.folk.law.let_go(key, t.harlan), "and nobody lets him go")
	check(_record(&"let_go").is_empty(), "no news of it")


# --- The drunk tank (merge 3) ---------------------------------------------------------------------------

## The lab's town at `h` on day 2, Harlan in the saloon. A drunk townsman there (TownLaw.drunk), or null.
func _saloon_drunk(h: float) -> HumanBody:
	t = Run.make(7, self)
	t.set_clock(2, h)
	t.place_all()
	if t.areas.has("hall:saloon"):
		t.you = (t.areas["hall:saloon"] as Dictionary).duplicate()
		t.harlan.position = t.you.pos
	for id: StringName in t.in_area("hall:saloon", false):
		if t.folk.law.drunk(t._token(id)):
			return t._token(id)
	return null


func _bar_record(verb: StringName) -> Dictionary:
	for i in range(t.folk.news.records.size() - 1, -1, -1):
		var r: Dictionary = t.folk.news.records[i]
		if r.get("bar", &"") == verb:
			return r
	return {}


func test_a_drunk_is_walked_in_and_sleeps_it_off() -> void:
	var man := _saloon_drunk(21.5)
	check(man != null, "a man drunk in the saloon at half nine (his drink hours)")
	if man == null:
		return
	var whom := man.person_id
	check(not t.folk.law.drunk(t._token(TownDrunk.ID)), "Sarge is TownDrunk's, not the tank's")
	var men: Array[StringName] = t.in_area("hall:saloon", false)
	men.erase(whom)
	var before: Dictionary = t.folk.regard.opinions(men[0]) if not men.is_empty() else {}
	var his := float(t.folk.regard.opinions(whom).liking)
	var heard := (t.folk.heard as Array).size()
	var key: String = t.folk.law.tank(man, t.harlan)
	check(key == String(whom), "on the jail's book (%s)" % key)
	var e: Dictionary = t.folk.law.kept.get(key, {})
	check(e.get("why") == "drunk", "kept as a drunk: %s" % e)
	var day_start := floorf(t.folk._abs_hours() / 24.0) * 24.0
	check(is_equal_approx(float(e.get("until", -1.0)), day_start + 24.0 + 9.0), "till nine the next morning (%s)" % e.get("until"))
	check(t.folk.state.get(whom) == &"out" and t.folk.book.rows.get(whom, {}).get("in") == &"jail", "out of the world, in the jail")
	var r := _bar_record(&"jailed_drunk")
	check(not r.is_empty() and r.whom == whom and r.who == TownNews.HARLAN, "the news: Harlan walked %s to the jail" % whom)
	if not r.is_empty() and not men.is_empty():
		var said: String = t.folk.news.line_of(men[0], int(r.id))
		check(said != "" and not "  " in said and not "{" in said, "a man in the room tells it: %s" % said)
	if not before.is_empty():
		check(float(t.folk.regard.opinions(men[0]).respect) > float(before.respect), "respected a little for it")
	check(float(t.folk.regard.opinions(whom).liking) < his, "he likes Harlan less")
	var lines: Array = (t.folk.heard as Array).slice(heard)
	check(lines.any(func(x: Array) -> bool: return String(x[1]).begins_with("tank.jail")), "his own word (%s)" % [lines])
	check(lines.any(func(x: Array) -> bool: return String(x[1]).begins_with("react.jailed_drunk")), "a hearer's (%s)" % [lines])
	# Sober at nine: back to his day.
	t.set_clock(3, 8.5)
	t.place_all()
	check(t.folk.law.kept.has(key), "still sleeping at half eight")
	t.set_clock(3, 9.25)
	t.place_all()
	check(not t.folk.law.kept.has(key), "slept it off by a quarter past nine")
	check(String(t.loc[whom].area) != "in:jail", "and out of the jail (%s)" % t.loc[whom].area)


func test_a_drunk_let_go_early_and_who_is_drunk() -> void:
	var man := _saloon_drunk(21.5)
	if man == null:
		check(false, "a man drunk in the saloon")
		return
	var key: String = t.folk.law.tank(man, t.harlan)
	check(t.folk.law.let_go(key, t.harlan), "let go before his hour")
	check(t.folk.law.kept.is_empty() and not t.folk.kept_out.has(man.person_id), "off the book, his day his own")
	# Who's past the line: not a man at his breakfast; the meta says so either way.
	t.set_clock(3, 7.0)
	t.place_all()
	var any_drunk := false
	for id: StringName in t.day_folk:
		any_drunk = any_drunk or t.folk.law.drunk(t._token(id))
	check(not any_drunk, "nobody drunk at seven in the morning")
	var tok: HumanBody = t._token(t.day_folk[0])
	tok.set_meta(&"drunk", true)
	check(t.folk.law.drunk(tok), "the meta makes a man drunk")
	tok.set_meta(&"drunk", false)
	check(not t.folk.law.drunk(tok), "and sober")
	# Saved and back, with its hour.
	var k2: String = t.folk.law.tank(man, t.harlan)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.folk.law.to_dict()))
	t.folk.law.from_dict(saved)
	check(t.folk.law.kept.has(k2) and t.folk.law.kept[k2].has("until"), "the sober hour comes back from a save")


func test_sarge_s_answers_don_t_run_dry() -> void:
	t = Run.make(7, self)
	t.set_clock(2, 15.0)
	t.place_all()
	var d: TownDrunk = t.folk.drunk
	var m := d.man()
	if m == null:
		check(false, "Sarge in the world at three")
		return
	t.harlan.position = m.global_position + Vector3(2.0, 0.0, 0.0)
	var hear: Array = d._hearers(m, null)
	# (Harlan as the player: the lab's tokens stand in for him.)
	var news_before: int = t.folk.news.records.size()
	var moved := 0
	for i in 6:
		var a: Dictionary = {}
		for h: HumanBody in hear:
			a[h.person_id] = t.folk.regard.opinions(h.person_id)
		d.answer(&"nod", t.harlan)
		for h: HumanBody in hear:
			if float(t.folk.regard.opinions(h.person_id).respect) > float(a[h.person_id].respect):
				moved += 1
				break
	if not hear.is_empty():
		check(moved == 6, "every nod is kept by the street, the line or not (%d of 6)" % moved)
		var news_n: int = t.folk.news.records.size() - news_before
		check(news_n == 1, "the day's first carried in the news, once (%d)" % news_n)


# --- Look the other way (merge 4) ------------------------------------------------------------------------

func _law_of(verb: StringName) -> Dictionary:
	for i in range(t.folk.news.records.size() - 1, -1, -1):
		var r: Dictionary = t.folk.news.records[i]
		if r.get("law", &"") == verb:
			return r
	return {}


## Two townsmen of `men` fight (a shoves b); Harlan stood `off` m from them. Returns [a, b].
func _fight(men: Array[StringName], off: float) -> Array[StringName]:
	var a: StringName = men[0]
	var b: StringName = men[1]
	var ta: HumanBody = t._token(a)
	var tb: HumanBody = t._token(b)
	var mid := (ta.position + tb.position) * 0.5
	var away: Vector3 = t.harlan.position - mid
	away.y = 0.0
	t.harlan.position = mid + (away.normalized() if away.length() > 0.1 else Vector3.FORWARD) * off
	Events.deed.emit(ta, &"shove", tb, tb.position)
	return [a, b]


func test_a_townsmen_s_fight_is_news() -> void:
	var men := _town()
	if men.size() < 3:
		check(false, "men about (%d)" % men.size())
		return
	var ab := _fight(men, 6.0)
	var r: Dictionary = t.folk.news.fight_of(ab[0], ab[1])
	check(not r.is_empty() and r.who == ab[0] and r.whom == ab[1], "a record: %s went for %s (%s)" % [ab[0], ab[1], r])
	if r.is_empty():
		return
	var n: int = t.folk.news.records.size()
	Events.deed.emit(t._token(ab[1]), &"shove", t._token(ab[0]), t._token(ab[0]).position)
	check(t.folk.news.records.size() == n, "a blow back is the same fight")
	for id: StringName in ab:
		check(not t.folk.news.version_of(id, int(r.id)).is_empty(), "%s holds it" % id)
	var v: Dictionary = t.folk.news.version_of(ab[1], int(r.id))
	check(TownNews.kind_of(v) == &"fight" and is_equal_approx(TownNews.size_of(v), 0.2), "small news (%s)" % TownNews.kind_of(v))
	for id: StringName in [men[2], ab[1], ab[0]]:
		var said: String = t.folk.news.line_of(id, int(r.id))
		if said != "":
			check(not "{" in said and not "  " in said, "%s tells it: %s" % [id, said])
	check(not t.folk.news.is_fight(t.harlan, &"shove", t._token(ab[0])), "Harlan's shove isn't a fight")
	check(t.folk.law.windows().is_empty(), "no badge, no window")


func test_the_deputy_who_looks_away() -> void:
	var men := _town()
	if men.size() < 3:
		check(false, "men about (%d)" % men.size())
		return
	StoryState.set_fact("nolaw.deputy", true)
	var law: TownLaw = t.folk.law
	var ab := _fight(men, 6.0)
	var whom: StringName = ab[1]
	var witness: StringName = men[2]
	var before: Dictionary = t.folk.regard.opinions(witness)
	var his: Dictionary = t.folk.regard.opinions(whom)
	var heard := (t.folk.heard as Array).size()
	check(law.crime(t.folk.news.fight_of(ab[0], ab[1]), t.harlan), "his window opens")
	check(not law.crime(t.folk.news.fight_of(ab[0], ab[1]), t.harlan), "once a fight")
	law.look_step(float(law.d.look_s) - 1.0)
	check(_law_of(&"looked_away").is_empty() and law.windows().size() == 1, "not yet")
	law.look_step(1.5)
	check(law.windows().is_empty(), "the window ran out")
	var r := _law_of(&"looked_away")
	check(not r.is_empty() and r.who == TownNews.HARLAN and r.whom == whom, "the news: Harlan looked away from %s (%s)" % [whom, r])
	if r.is_empty():
		StoryState.clear("nolaw.deputy")
		return
	check(not t.folk.news.version_of(whom, int(r.id)).is_empty(), "the wronged man holds it")
	var said: String = t.folk.news.line_of(whom, int(r.id))
	check(said != "" and not "{" in said, "in words: %s" % said)
	var after: Dictionary = t.folk.regard.opinions(whom)
	check(float(after.respect) < float(his.respect) and float(after.trust) < float(his.trust), "the wronged man thinks less of him")
	var w_after: Dictionary = t.folk.regard.opinions(witness)
	check(float(w_after.respect) <= float(before.respect), "a man by respects him no more (%.3f -> %.3f)" % [before.respect, w_after.respect])
	var lines: Array = (t.folk.heard as Array).slice(heard).filter(func(e: Array) -> bool: return String(e[1]).begins_with("react.looked_away"))
	check(lines.size() <= 2 and not lines.any(func(e: Array) -> bool: return StringName(String(e[0])) == whom), "a witness or two says so, not the man himself (%d)" % lines.size())
	StoryState.clear("nolaw.deputy")


func test_a_crime_answered_in_time() -> void:
	var men := _town()
	if men.size() < 4:
		check(false, "men about (%d)" % men.size())
		return
	var law: TownLaw = t.folk.law
	var ab := _fight(men, 6.0)
	check(not law.crime(t.folk.news.fight_of(ab[0], ab[1]), t.harlan), "no badge, not his to answer")
	StoryState.set_fact("nolaw.deputy", true)
	var far := _fight([men[2], men[3]], float(law.d.look_m) + 2.0)
	check(not law.crime(t.folk.news.fight_of(far[0], far[1]), t.harlan), "too far off to be his")
	# A shout answers it.
	ab = _fight(men, 6.0)
	check(law.crime(t.folk.news.fight_of(ab[0], ab[1]), t.harlan), "a window")
	Events.shouted.emit(t.harlan, &"hey")
	check(law.windows().is_empty(), "his shout answers it")
	# G taken by TownLaw itself (a shout taker: the drunk tank's word, a drunk by) answers it first (#1433 merge 5:
	# the bench's G at a fight led the drunk rancher off instead, and the fight ran out as looked away).
	ab = _fight(men, 6.0)
	law.crime(t.folk.news.fight_of(ab[0], ab[1]), t.harlan)
	check(law.shout_words(t.harlan).begins_with("Break it up"), "his word is on the fight")
	law.shouted(t.harlan)
	check(law.windows().is_empty(), "G answers it")
	# Stepping between them answers it.
	var cd := _fight([men[2], men[3]], 6.0)
	law.crime(t.folk.news.fight_of(cd[0], cd[1]), t.harlan)
	t.harlan.position = t._token(cd[1]).position + Vector3(1.0, 0.0, 0.0)
	law.look_step(float(law.d.look_s) + 1.0)
	check(law.windows().is_empty() and _law_of(&"looked_away").is_empty(), "stepped between them: answered, not looked away")
	check(law.log.any(func(e: Array) -> bool: return e[0] == "answered_crime"), "logged as answered")
	StoryState.clear("nolaw.deputy")
