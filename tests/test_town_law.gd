extends TestCase
## The law's verbs (#1433, docs/briefs/law-verbs.md; TownLaw): an arrest gets an answer. Run on the
## social lab's town (the game's ValleyFolk, TownNews, TownRegard, TownBarks on tokens, no bodies):
## - the news: a record `arrest`, who Harlan, whom the man, held by him and the men who saw it; told
##   only (0.35), or the whole town's overnight when the town holds him the shooter of a man (and the
##   day isn't made uneasy by it); a version with who dropped says `.nobody`, not a blank;
## - regard: those who saw it respect him more, the man arrested likes him less;
## - lines: the nearest witnesses say `react.arrest` (the shooter's line for a shooter);
## - a scene's arrest (an act's man) and one not by Harlan are left alone.

const Run := preload("res://experiments/social_lab/lab_run.gd")

var t: RefCounted


func after_each() -> void:
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


## The lab's town at 11 on day 2, Harlan at the out-of-doors area with the most men in it. Returns them.
func _town() -> Array[StringName]:
	t = Run.make(7, self)
	t.set_clock(2, 11.0)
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
