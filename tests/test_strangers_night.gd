extends TestCase
## The jailed stranger's friends (#2292, StrangersNight), its rules on the social lab's town (no bodies: those are
## test_strangers_night_valley.gd's):
## - it's owed only with one of theirs in the jail and one or more got clear, for an hour of that night, the same for the
##   same run; let him go before it and nobody's coming;
## - who comes, and how far he'd go, is his own nerve less what he's seen of you: enough of it and they stay away; the green
##   one only goes behind another;
## - nobody there: the same minds; he's out of the jail and off the book and the whole town has it, or he's in there still;
##   either way it's over by morning, once;
## - it's saved and loaded as it stood; every line's there.

const Run := preload("res://experiments/social_lab/lab_run.gd")
const HARVE := "stranger_harve"
const CULLEN := "stranger_cullen"
const NEWT := "stranger_newt"

var t: RefCounted
var st: TownStrangers


func after_each() -> void:
	st = null
	StoryState.clear()
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


func _town(run_seed := 7) -> void:
	t = Run.make(run_seed, self)
	StoryState.set_fact("nolaw.murder", "done")
	StoryState.set_fact("nolaw.morning", true)
	StoryState.set_fact("nolaw.deputy", true)
	StoryState.when["nolaw.deputy"] = [1, 0.0]
	t.set_clock(4, 20.5)
	t.place_all()
	st = t.folk.happen.strangers


## `jailed` in the cells from tonight, `off` ridden off with their guns; the deputy seen to do `stops` and `guns`.
func _jail(jailed: Array, off: Array, stops := 0, guns := 0) -> void:
	for id: String in jailed:
		t.folk.law.kept[id] = {"since": t.folk._abs_hours(), "why": "strangers", "whom": id, "name": "", "folk": false, "until": t.folk.law.sober_until(12.0)}
	var v := st._fresh({"day": t.folk.town_day(), "h": 19.3, "men": jailed + off})
	v.merge({"jailed": jailed, "taken": jailed, "off": off, "armed": off, "stops": stops, "guns": guns}, true)
	st.night.owed = {}
	st.night.owe(v)


func _wake(day: int, h := 6.5) -> void:
	t.set_clock(day, h)
	t.place_all()
	(t.folk.happen as TownHappenings).stand_aside("hours")


func _story(verb: StringName) -> Array:
	return t.folk.news.records.filter(func(r: Dictionary) -> bool: return r.get("happen", &"") == verb)


func test_what_brings_them() -> void:
	_town()
	_jail([HARVE], [CULLEN])
	var o := st.night.owed.duplicate(true)
	check(not o.is_empty() and int(o.day) == 4 and float(o.h) >= 22.2 and float(o.h) <= 23.2, "tonight, late (%s)" % [o])
	_jail([HARVE], [CULLEN])
	check(str(st.night.owed) == str(o), "the same run, the same hour and the same luck")
	_jail([HARVE], [])
	check(st.night.owed.is_empty(), "nobody got clear, nobody comes")
	_jail([], [CULLEN])
	check(st.night.owed.is_empty(), "nobody jailed, nothing to come for")
	_jail([HARVE], [CULLEN])
	t.folk.law.let_go(HARVE, t.harlan)
	check(st.night.owed.is_empty(), "let go before dark, and nobody's coming")
	_wake(5)
	check(_story(&"strangers_broke").is_empty() and st.night.last.is_empty(), "nor came")
	var r := _story(&"strangers_let_go")
	if check(r.size() == 1, "and the town has it that he was let go"):
		var line: String = t.folk.news.line_of(&"barkeep", int(r[0].id), TownNews.HARLAN)
		check("let" in line and "last night" in line and not "{" in line, "to his face: %s" % line)
		t.folk.news.happen_to(&"doctor", int(r[0].id), StringName(HARVE))  # (told on overnight: the town's own clock isn't run here)
		check(t.folk.badge.job._remark_of(int(r[0].id), t.folk.news.version_of(&"doctor", int(r[0].id))) == "strangers_let_go", "and the doctor has a word on it %s" % [t.folk.news.version_of(&"doctor", int(r[0].id))])


func test_one_word_won_t_turn_a_man_who_s_come_all_that_way() -> void:
	_town()
	_jail([HARVE], [CULLEN])
	st.night.owed.luck[CULLEN] = -1.0
	check(not st.night.dares("door_at"), "he wouldn't have the door in")
	for roll in 40:  # (however he takes it: his answer's a roll of the town's dice)
		st.hp.rng.seed = roll
		st.visit = st._fresh({"day": 4, "h": 22.5, "men": [CULLEN]})
		st.visit.merge({"night": true, "owed": st.night.owed, "phase": "in"}, true)
		st.h = {"phase": "call", "a": CULLEN, "b": CULLEN, "t": 0.0, "say_t": 0.0, "words": 0, "heat": 0.0, "waits": 0.0}
		st.night.stopped(t.harlan)
		var told := "%d, %s" % [roll, st.hp.log.back()]
		check(st.visit.phase == "in" and int(st.visit.stops) == 1 and st.h.get("lean", "") != "guns", "told no, he argues it (%s)" % told)
		check(is_zero_approx(st.fear_of(st.visit)), "and it hasn't frightened him (%s)" % told)
	st.visit = {}
	st.h = {}


func test_who_comes_is_his_own_mind() -> void:
	_town()
	_jail([CULLEN], [HARVE, NEWT])
	for id: String in st.night.owed.luck:
		st.night.owed.luck[id] = 0.0
	check(st.night.comers() == [HARVE, NEWT], "one taken, and that's all they've seen: he comes, and the green one behind him %s" % [st.night.comers()])
	check(st.night.dares("door_at") and st.night.dares("guns_at"), "and he'd go a long way")
	st.night.owed.men = [NEWT]
	check(st.night.comers() == [], "the green one won't come by himself")
	_jail([CULLEN], [HARVE], 2, 0)
	st.night.owed.luck[HARVE] = 0.0
	check(st.night.comers() == [HARVE] and not st.night.dares("guns_at"), "told off twice as well, he comes, but not to shoot (%.2f)" % st.night.will(&"stranger_harve"))
	_jail([CULLEN], [HARVE], 2, 2)
	st.night.owed.luck[HARVE] = 0.0
	check(st.night.comers() == [], "and a gun pulled on him twice keeps him away (%.2f)" % st.night.will(&"stranger_harve"))
	st.night.owed.luck[HARVE] = 1.0
	var bold := st.night.will(&"stranger_harve")
	st.night.owed.luck[HARVE] = -1.0
	check(bold > st.night.will(&"stranger_harve"), "it's partly how he feels that night")


func test_nobody_there_and_he_s_gone() -> void:
	_town()
	_jail([CULLEN], [HARVE, NEWT])
	st.night.owed.luck[HARVE] = 0.5
	_wake(5)
	check(t.folk.law.kept.is_empty(), "he's off the book %s" % [t.folk.law.kept])
	var r := _story(&"strangers_broke")
	if not check(r.size() == 1, "one night, one story (%d)" % r.size()):
		return
	check(int(r[0].day) == 4 and not bool(r[0].harlan), "last night's, and not the deputy's doing %s" % [r[0]])
	var news: TownNews = t.folk.news
	var rid := int(r[0].id)
	check(news._town().all(func(id: StringName) -> bool: return not news.version_of(id, rid).is_empty()), "the whole town has it")
	var line := news.line_of(&"barkeep", rid, TownNews.HARLAN)
	check("jail" in line and "last night" in line and not "{" in line, "he tells it: %s" % line)
	check(not news._town().any(func(id: StringName) -> bool: return news.version_of(id, rid).get("how", &"") == &"saw" and news.version_of(id, rid).who != &""), "and nobody says he saw who")
	check(t.folk.badge.job._remark_of(rid, news.version_of(&"doctor", rid)) == "strangers_broke", "the doctor has it against him")
	_wake(6)
	check(_story(&"strangers_broke").size() == 1 and st.night.owed.is_empty(), "and it's over")


func test_nobody_there_and_he_s_in_it_still() -> void:
	_town()
	_jail([CULLEN], [HARVE], 2, 0)
	st.night.owed.luck[HARVE] = 0.0
	st.d.friends.door_at = 0.9
	_wake(5)
	check(t.folk.law.kept.has(CULLEN) and st.night.last.how == "called", "they called to him and went home %s" % [st.night.last])
	check(_story(&"strangers_broke").is_empty() and _story(&"strangers_tried").is_empty(), "and there's nothing for the town to tell")
	st.d.friends.door_at = 0.36
	_jail([CULLEN], [HARVE], 2, 2)
	st.night.owed.luck[HARVE] = -1.0
	t.folk.law.kept[CULLEN].until += 24.0  # (kept over another night)
	_wake(6)
	check(t.folk.law.kept.has(CULLEN) and st.night.last.how == "nobody", "or nobody came at all %s" % [st.night.last])


func test_it_s_saved_as_it_stood() -> void:
	_town()
	_jail([CULLEN], [HARVE, NEWT], 1, 0)
	var o := st.night.owed.duplicate(true)
	var kept := bytes_to_var(var_to_bytes(t.folk.happen.to_dict())) as Dictionary
	st.night.owed = {}
	t.folk.happen.from_dict(kept)
	check(str(st.night.owed) == str(o), "what's owed is, after a load (%s)" % [st.night.owed])
	st.night.owed.luck[HARVE] = 0.5
	_wake(5)
	kept = bytes_to_var(var_to_bytes(t.folk.happen.to_dict())) as Dictionary
	t.folk.happen.from_dict(kept)
	check(st.night.owed.is_empty() and st.night.last.how == "got" and t.folk.law.kept.is_empty(), "and in the morning, that he's gone (%s)" % [st.night.last])


func test_every_line_of_it_is_there() -> void:
	for k: String in ["boast", "call.1", "call.2", "cell.1", "cell.2", "asks", "asks.1", "asks.2", "not_worth", "door.0", "door.1", "door.2", "door.3", "in", "stand", "wont", "guns", "guns.1", "guns.2", "thats_it",
			"waits", "waited", "obliged", "freed", "got_him", "goes", "town", "told", "after.nobody", "after.called", "after.tried"]:
		check(not TownScript.words("strangers.night." + k).is_empty(), "strangers.night.%s has words" % k)
	for k: String in ["boast", "call.1", "call.2", "asks", "asks.2", "door.0", "door.1", "door.2", "door.3", "in", "got_him", "wont", "waits", "after.called", "after.tried"]:
		var one := TownScript.words("strangers.night.alone." + k)
		check(not one.is_empty() and not one.any(func(x: Variant) -> bool: return " us" in str(x) or "We" in str(x) or "They" in str(x)), "a man by himself has his own %s" % k)
	# (Said as it ends, or when it's over: with `needs` of a visit running they're swallowed. Played: he went without a word.)
	for k: String in ["goes", "got_him", "obliged", "waited", "not_worth", "town", "told", "boast", "after.nobody", "after.called", "after.tried", "alone.got_him"]:
		check(not (TownScript.says_needs("strangers.night." + k)).has("happening"), "%s can be said as they go" % k)
	for v: StringName in TownDeputy.NIGHT:
		check(v in TownNews.WHOLE_TOWN and not TownScript.words("news.happen.%s" % v).is_empty(), "the town has a word for %s" % v)
		check(not TownScript.words("deputy.heard.%s" % v).is_empty() and (String(v) in TownDeputy.FOR or String(v) in TownDeputy.AGAINST), "so has the doctor")


## Two in the jail have a cell each.
func test_a_cell_each() -> void:
	_town()
	var law: TownLaw = t.folk.law
	law.kept = {"a": {"slot": 0, "whom": "a"}, "b": {"slot": 1, "whom": "b"}, "c": {"whom": "c"}}
	law._cells = {"a": null, "b": null}
	check(law._free_slot("c") == 2, "the third of them has the third")
	law._cells.erase("a")
	check(law._free_slot("c") == 0, "and the first, once it's empty")
	law.kept = {}
	law._cells = {}
