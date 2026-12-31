extends TestCase
## The manners list (#1274, TownManners, config/manners.json): each row's three parts, on the social lab's
## town (the game's ValleyFolk, TownRegard, TownNews, TownManners on tokens, no bodies; the acts' bodies are
## test_manners_valley.gd's):
## - **noticed only if sensed**: a man out of sight of the one who did it never answers;
## - **the answer by temper or regard**: a hothead and a mild man answer the same row differently, and a man
##   who likes Harlan differently from one who doesn't;
## - **it sticks**: held, the next day he says its later line to whoever did it (Harlan or a townsman), and
##   the same after a save and a load into a fresh town;
## and the rules for the whole list: a townsman who breaks a row gets its answer with Harlan out of the room;
## a kindness is answered with a kindness; a manners deed can't push Relations past wary (RUDE_CAP).

const Run := preload("res://experiments/social_lab/lab_run.gd")

var t: RefCounted


func after_each() -> void:
	StoryState.clear()
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


## The lab's town on `day` at `hour`, Harlan in saloon B's bar room with the barkeep. Returns the area.
func _saloon(day: int, hour: float, facts: Dictionary = {}) -> String:
	t = Run.make(7, self)
	for k: String in facts:
		StoryState.set_fact(k, facts[k])
	t.set_clock(day, hour)
	t.place_all()
	var area := String(t.loc.get(&"barkeep", {}).get("area", ""))
	_harlan_to(area)
	return area


func _harlan_to(area: String) -> void:
	if t.areas.has(area):
		t.you = (t.areas[area] as Dictionary).duplicate()
		t.harlan.position = t.you.pos


## Harlan somewhere else (an out-of-doors area with nobody of `ids` in it).
func _harlan_away(ids: Array) -> void:
	for a: String in t.areas:
		var x: Dictionary = t.areas[a]
		if x.get("indoors", false) or x.get("away", false):
			continue
		if not ids.any(func(id: StringName) -> bool: return String(t.loc.get(id, {}).get("area", "")) == a):
			_harlan_to(a)
			return


func _m() -> TownManners:
	return t.folk.manners


## Lines said since `from` by `pid` whose id starts with `prefix`.
func _said(from: int, pid: String, prefix: String) -> Array:
	return (t.folk.heard as Array).slice(from).filter(func(e: Array) -> bool:
		return String(e[0]) == pid and String(e[1]).begins_with(prefix))


func _put(id: StringName, area: String) -> void:
	t.loc[id] = (t.areas[area] as Dictionary).duplicate()
	t._token(id).position = t.loc[id].pos


func test_noticed_only_if_sensed() -> void:
	var area := _saloon(2, 20.6)
	check(area.begins_with("hall:"), "the barkeep in his bar room (%s)" % area)
	_put(&"earl", area)
	var h := (t.folk.heard as Array).size()
	var who := _m().broke("earls_chair", t.harlan, t.harlan.position, {"owner": "earl"})
	check(who.has(&"earl") and who.has(&"barkeep"), "Earl and the barkeep, there, answer it (%s)" % [who])
	check(_said(h, "earl", "manners.earls_chair.over").size() == 1, "Earl: you're in his chair")
	check(_said(h, "barkeep", "manners.earls_chair.warn").size() == 1, "the barkeep warns you")
	# Out of their sight: the same row, a fresh incident, answered by nobody.
	StoryState.clear()
	t.close()
	area = _saloon(2, 20.6)
	_put(&"earl", area)
	_harlan_away([&"earl", &"barkeep"])
	check(not t.sees(&"earl", &"harlan"), "Earl doesn't see Harlan now")
	who = _m().broke("earls_chair", t.harlan, t.harlan.position, {"owner": "earl"})
	check(who.is_empty(), "nobody who didn't see it answers (%s)" % [who])
	check(_m().holds(&"earl", TownManners.HARLAN, "earls_chair").is_empty(), "nor holds it")


func test_the_answer_goes_by_temper() -> void:
	var area := _saloon(2, 20.6)
	_put(&"rancher", area)
	_put(&"miner", area)
	var r: Dictionary = _m().rows["bar_spot"]
	check(_m().temper(&"rancher") >= 0.6 and _m().temper(&"miner") < 0.6, "the rancher's a hothead, the miner isn't")
	var hot := _m().answer_for(r, &"rancher", t.harlan, "owner", 1)
	var mild := _m().answer_for(r, &"miner", t.harlan, "owner", 1)
	check(bool(hot.get("shove", false)) and String(hot.line) == "manners.bar_spot", "the hothead crowds and shoves (%s)" % hot)
	check(not mild.get("shove", false) and String(mild.line) == "manners.bar_spot.mild", "the mild man crowds and lets it be (%s)" % mild)
	var h := (t.folk.heard as Array).size()
	_m().broke("bar_spot", t.harlan, t.harlan.position, {"owner": "rancher", "spot": t.harlan.position})
	_m().broke("bar_spot", t.harlan, t.harlan.position, {"owner": "miner", "spot": t.harlan.position})
	check(_said(h, "rancher", "manners.bar_spot").size() == 1 and _said(h, "rancher", "manners.bar_spot.mild").is_empty(), "the rancher's own words")
	check(_said(h, "miner", "manners.bar_spot.mild").size() == 1, "the miner's milder ones")
	# The second time, the chair's man says so.
	var rk: Dictionary = _m().rows["chair_knocked"]
	check(String(_m().answer_for(rk, &"miner", t.harlan, "owner", 1).line) == "manners.chair_knocked", "first time, a word")
	check(String(_m().answer_for(rk, &"miner", t.harlan, "owner", 2).line) == "manners.chair_knocked.again", "second time: that's twice")


func test_the_answer_goes_by_regard() -> void:
	_saloon(2, 20.6)
	var r: Dictionary = _m().rows["tracked"]
	var cool := _m().answer_for(r, &"barkeep", t.harlan, "other", 1)
	check(String(cool.line) == "manners.tracked" and int(cool.get("price", 0)) > 0, "a man he's no reason to like: dearer drinks (%s)" % cool)
	t.folk.regard.deeds[&"barkeep"] = {"manners_kind": 3.0}  # (kindnesses enough: he likes Harlan)
	check(t.folk.regard.band(&"barkeep") == &"warm", "the barkeep warm to Harlan (%s)" % t.folk.regard.band(&"barkeep"))
	var warm := _m().answer_for(r, &"barkeep", t.harlan, "other", 1)
	check(String(warm.line) == "manners.tracked.warm" and int(warm.get("price", 0)) == 0, "warm: a sigh, no price (%s)" % warm)


func test_it_sticks_the_next_day_and_through_a_save() -> void:
	var area := _saloon(2, 20.6)
	_put(&"earl", area)
	var before: Dictionary = t.folk.regard.opinions(&"earl")
	_m().broke("earls_chair", t.harlan, t.harlan.position, {"owner": "earl"})
	check(float(t.folk.regard.opinions(&"earl").liking) < float(before.liking), "Earl likes him less")
	var news := (t.folk.news.records as Array).filter(func(r: Dictionary) -> bool: return r.get("bar", &"") == &"earls_chair")
	check(news.size() == 1, "it's news (TownNews.bar)")
	var h := (t.folk.heard as Array).size()
	_m().look_later(t.harlan)
	check(_said(h, "earl", "manners.earls_chair.later").is_empty(), "not again the same day")
	var snap: Dictionary = Run.snapshot(t)
	# The next day, the same town: he says so.
	t.set_clock(3, 20.6)
	t.place_all()
	_put(&"earl", area)
	_harlan_to(area)
	h = (t.folk.heard as Array).size()
	_m().look_later(t.harlan)
	check(_said(h, "earl", "manners.earls_chair.later").size() == 1, "the next day, Earl brings it up")
	_m().look_later(t.harlan)
	check(_said(h, "earl", "manners.earls_chair.later").size() == 1, "once a day")
	# Saved and loaded into a fresh town: the same.
	t.close()
	t = Run.make(7, self)
	t.set_clock(3, 20.6)
	Run.restore(t, snap)
	t.place_all()
	_put(&"earl", area)
	_harlan_to(area)
	check(not _m().holds(&"earl", TownManners.HARLAN, "earls_chair").is_empty(), "held through the save")
	h = (t.folk.heard as Array).size()
	_m().look_later(t.harlan)
	check(_said(h, "earl", "manners.earls_chair.later").size() == 1, "loaded, Earl brings it up the next day")
	check(float(t.folk.regard.opinions(&"earl").liking) < float(before.liking), "and still likes him less")
	# Past remember_days, let go.
	t.set_clock(3 + int(_m().d.remember_days) + 1, 20.6)
	check(_m().holds(&"earl", TownManners.HARLAN, "earls_chair").is_empty(), "forgotten after %d days" % int(_m().d.remember_days))


func test_a_townsman_gets_the_answer_too() -> void:
	# Earl's dead (No Law): the loudmouth takes Earl's chair, as he does once Earl's buried (#1427); the
	# drifter minds it, Harlan nowhere near.
	var area := _saloon(4, 20.6, {"nolaw.murder": "done", "nolaw.earl": "undertaker"})
	_put(&"drifter", area)
	_put(&"loudmouth", area)
	_harlan_away([&"drifter", &"loudmouth"])
	var lm: HumanBody = t._token(&"loudmouth")
	var h := (t.folk.heard as Array).size()
	var who := _m().broke("empty_chair", lm, lm.position, {})
	check(who == [&"drifter"], "the drifter minds it (%s)" % [who])
	check(_said(h, "drifter", "manners.empty_chair").size() == 1, "and says so")
	check(not _m().holds(&"drifter", "loudmouth", "empty_chair").is_empty(), "he holds it against the loudmouth")
	check(_m().holds(&"drifter", TownManners.HARLAN, "empty_chair").is_empty(), "not against Harlan")
	check((t.folk.news.records as Array).filter(func(r: Dictionary) -> bool: return r.get("bar", &"") == &"empty_chair").is_empty(),
			"a townsman's manners aren't Harlan's news")
	var rel := _m().broke("earls_chair", lm, lm.position, {"owner": "earl"})
	check(rel.is_empty(), "Earl's own row is for Earl alive (the story's facts)")
	t.set_clock(5, 20.6)
	t.place_all()
	_put(&"drifter", area)
	_put(&"loudmouth", area)
	h = (t.folk.heard as Array).size()
	_m().look_later(null)
	check(_said(h, "drifter", "manners.empty_chair.later").size() == 1, "the next night, the drifter's word to the loudmouth")


func test_a_kindness_is_answered_with_one() -> void:
	_saloon(2, 20.6)
	var before: Dictionary = t.folk.regard.opinions(&"barkeep")
	_m().kindness(t.harlan, "round")
	var e := _m().holds(&"barkeep", TownManners.HARLAN, "kindness")
	check(not e.is_empty() and not bool(e.given), "the barkeep owes him one")
	check(float(t.folk.regard.opinions(&"barkeep").liking) > float(before.liking), "and likes him more")
	_m().kindness(t.harlan, "round")
	check(int(_m().holds(&"barkeep", TownManners.HARLAN, "kindness").n) == 1, "one drink owed, not two")


func test_the_price_and_the_damage() -> void:
	var area := _saloon(2, 20.6)
	_m().broke("tracked", t.harlan, t.harlan.position, {})
	check(_m().surcharge() == 5, "mud on his floor: five cents on (%d)" % _m().surcharge())
	_m().paid()
	_m().paid()
	check(_m().surcharge() == 0, "for two drinks")
	var before: StringName = t.folk.regard.band(&"barkeep")
	_m().broke("wreck", t.harlan, t.harlan.position, {})
	check(_m().surcharge() == 100, "a chair broken: a dollar owed (%d)" % _m().surcharge())
	check(t.folk.regard.band(&"barkeep") == &"cold", "and he's cold with him (was %s)" % before)
	_m().paid()
	check(_m().surcharge() == 0 and t.folk.regard.band(&"barkeep") != &"cold", "paid, he isn't (%s)" % t.folk.regard.band(&"barkeep"))
	check(area != "", "(the bar room)")


## Barred for days (#2231): a man laid out costs you `barred_days` town days at the bar, kept through a save, whatever
## you'd been told out for already that night; and a day comes off for what's paid from the next day on.
func test_a_man_laid_out_bars_you_for_days_through_a_save() -> void:
	_saloon(4, 20.6)
	var m := _m()
	m.broke("fists_more", t.harlan, t.harlan.position, {})
	check(m.barred() and m.barred_till() == 4, "gone on hitting a man: tonight only (till day %d)" % m.barred_till())
	check(m.barred_line("bar") == "manners.barred.bar", "and his word's for tonight")
	m._owes["fists_down"] = {"at": t.harlan.position, "t": m._ran(), "day": 4, "incident": 99}
	check(m.barred_till() < 4 + m._ban_days("fists_down") - 1, "then the man goes down: that's more than tonight's, still owed")
	m.broke("fists_down", t.harlan, t.harlan.position, {})
	var days := m._ban_days("fists_down")
	check(days >= 2 and m.barred_till() == 4 + days - 1, "barred %d days, today the first (till day %d)" % [days, m.barred_till()])
	check(m.told_out_today() and not m.may_shorten(), "no talking him round the same night")
	check(m._speech_barred("days", null, {}) and m._speech_barred(true, null, {}), "a line of days to come is true")
	# Slept, saved and loaded into a fresh town's manners: the same each of those days, then over.
	var data: Dictionary = m.d
	var kept := TownManners.new(null, data)
	kept.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	check(kept.barred_till() == m.barred_till(), "the same last day after a save (%d)" % kept.barred_till())
	m.from_dict(kept.to_dict())
	for i in range(1, days):
		t.set_clock(4 + i, 18.0)
		check(m.no_favours(), "nothing on the house")
		check(m.barred() and m.may_shorten(), "day %d: still barred" % (4 + i))
	check(not m._speech_barred("days", null, {}), "the last day: nothing said of tomorrow")
	var h: int = (t.folk.heard as Array).size()
	m.look_later(t.harlan)
	check(_said(h, "barkeep", "manners.fists").is_empty(), "barred, he doesn't ask if you're here to drink")
	t.set_clock(4 + days, 18.0)
	check(not m.barred(), "day %d: he pours for you again" % (4 + days))
	check(not m._speech_barred(true, null, {}), "and no line says otherwise")
	h = (t.folk.heard as Array).size()
	m.look_later(t.harlan)
	m.look_later(t.harlan)
	check(_said(h, "barkeep", "manners.fists.later").size() == 1, "his word on it once, for the two things he holds (%s)" % [_said(h, "barkeep", "manners.")])


func test_a_ban_is_shortened_by_what_you_pay() -> void:
	_saloon(4, 20.6)
	var m := _m()
	m.broke("fists_down", t.harlan, t.harlan.position, {})
	m.broke("wreck", t.harlan, t.harlan.position, {})
	t.set_clock(5, 18.0)
	var till := m.barred_till()
	check(m.barred_slots().day == Calendar.weekday_name(till + 1), "he names the day he'll serve you (%s)" % m.barred_slots().day)
	check(not m.shorten(1) and m.barred_till() == till - 1, "a day off (till %d)" % m.barred_till())
	check(m.barred_slots().day == Calendar.weekday_name(till), "and the day he names moves with it")
	m.settle()
	check(m.owed() == 0, "the damage paid")
	check(m.shorten(1) and not m.barred(), "another, and he's let back in")
	var h: int = (t.folk.heard as Array).size()
	m.look_later(t.harlan)
	check(_said(h, "barkeep", "manners.fists").is_empty(), "with no more said of it on top that day")
	t.set_clock(6, 18.0)
	check(not m.barred(), "for good")


func test_petty_stays_petty() -> void:
	# Relations' pressure from rude deeds is capped: no row can start a fight on its own.
	var me := Node.new()
	var him := Node.new()
	var r := Relations.new(me, 1.0)
	for i in 200:
		r.perceive(him, &"rude", me)
		r.tick(0.5)
	check(r.entry(him).pressure <= Relations.RUDE_CAP + 0.001, "pressure capped (%.2f)" % r.entry(him).pressure)
	check(r.stance(him) <= Relations.Stance.WARY, "wary at most (%d)" % r.stance(him))
	r.perceive(him, &"shove", me)
	check(r.entry(him).pressure > Relations.RUDE_CAP, "a shove on top still counts")
	me.free()
	him.free()
	# Every row's regard alone leaves a man short of cold (but the wreck, which is meant to).
	_saloon(2, 20.6)
	for id: String in _m().rows:
		var k := String((_m().rows[id] as Dictionary).get("regard", ""))
		if k == "" or id == "wreck":
			continue
		var o := {"trust": 0.0, "fear": 0.0, "liking": 0.0, "respect": 0.0}
		TownRegard._add(o, (t.folk.regard.dials.deeds as Dictionary).get(k, {}))
		check(t.folk.regard.band_of(o) != &"cold", "%s alone doesn't turn a man cold" % id)


## #2292, played blind: two men shot dead at the bar, and the barkeep poured the man who did it a drink the next night.
func test_a_man_shot_in_the_house_is_the_house_shut_to_him() -> void:
	var area := _saloon(4, 21.0)
	var m: TownManners = t.folk.manners
	var news: TownNews = t.folk.news
	var r := news._new_record(&"killing", t.harlan.position)
	r.merge({"who": TownNews.HARLAN, "whom": &"miner"}, true)
	var v := news._version(BarService.BARKEEP, r, &"saw")
	v.merge({"who": TownNews.HARLAN, "whom": &"miner", "first": &"miner", "down": true, "dead": true, "shots": 1}, true)
	m.answer_shots(t.harlan)
	check(not m.barred(), "the miner drew first: no quarrel of the house's")
	v.first = TownNews.HARLAN
	_harlan_away([&"barkeep"])
	m.answer_shots(t.harlan)
	check(not m.barred(), "nobody there to be told")
	t.set_clock(5, 21.0)
	t.place_all()
	_harlan_to(area)
	m.answer_shots(t.harlan)
	check(m.barred(), "back in the next night: told out")
	check(m.barred_till() == 5 + 6, "for a week (%d)" % m.barred_till())
	var was: int = m.held[String(BarService.BARKEEP)]["harlan"]["shot"].n
	m.answer_shots(t.harlan)
	check(int(m.held[String(BarService.BARKEEP)]["harlan"]["shot"].n) == was, "once for the one shooting")


## #2292, played blind: ten seconds after a man had hold of her, "You'd not buy a lady a drink, Jory?"
func test_no_easy_talk_between_two_who_ve_had_hands_on_each_other() -> void:
	_saloon(4, 21.0)
	var o := Overheard.new(t.folk)
	check(not o._at_odds(["saloon_girl", "miner"]), "nothing between them")
	var r: Dictionary = (t.folk.news as TownNews)._new_record(&"rough", t.harlan.position)
	r.merge({"happen": &"pester", "who": &"miner", "whom": &"saloon_girl"}, true)
	check(o._at_odds(["saloon_girl", "miner"]), "he's been at her")
	check(not o._at_odds(["saloon_girl", "earl"]), "Earl hasn't")
	t.set_clock(5, 21.0)
	check(o._at_odds(["saloon_girl", "miner"]), "nor the next day")
	t.set_clock(6, 21.0)
	check(not o._at_odds(["saloon_girl", "miner"]), "then it's let lie")
