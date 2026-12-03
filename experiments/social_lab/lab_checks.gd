extends RefCounted
## The social lab's rule checks (#1423), asked every step and every day. Each failure is kept with its
## rule, seed, day and hour (`fails`, the first `KEEP` of each rule in full; `agg.checks` counts all).
## A rule the game has nothing to check against yet (no funeral for a townsman, no lead marked in an
## exchange) is a finding of the report, not a failure here.
##
## The rules: nobody remembers what he couldn't have sensed; news never reaches a man before it could;
## the dead don't talk, hear, walk or learn; nobody hears the same line twice in a town day; regard stays
## in bounds and moves the way its dial says; nobody in two places; day kinds follow the facts; the
## missions table never starts an act whose facts or day don't stand; every verb the game has gets an
## answer (a line, the news or regard); no line goes out with a slot unfilled.

const HARLAN := &"harlan"
const KEEP := 6

var fails: Array = []
## pid -> {rid: true}: the versions as they stood after the last step.
var known := {}
## rid -> {pid: true}: who could have sensed it (saw or heard), from the stand-in world at the time.
var sensed_ids := {}
## Who has heard which line today (`<pid>|<line>`).
var heard_today := {}
var _day_bands := {}
var _retold := {}


func fail(t: RefCounted, rule: String, text: String) -> void:
	t._count(t.agg.checks, rule)
	var n := int(t.agg.checks[rule])
	if n <= KEEP:
		fails.append({"rule": rule, "seed": t.seed_value, "day": t.day, "hour": snappedf(t.hour, 0.01), "text": text})
	if t.today.has("fail") and (t.today.fail as Array).size() < 30:
		t.today.fail.append("%s: %s" % [rule, text])


# --- Each step ---------------------------------------------------------------------------------------

func step(t: RefCounted, _d: int, h: float) -> void:
	var news: TownNews = t.folk.news
	var turn := is_equal_approx(h, 5.0)
	for pid: Variant in news.versions:
		var mine: Dictionary = news.versions[pid]
		var had: Dictionary = known.get(pid, {})
		for rid: Variant in mine:
			if had.has(rid):
				continue
			_new_version(t, StringName(String(pid)), int(rid), mine[rid], turn)
	known = {}
	for pid: Variant in news.versions:
		known[pid] = {}
		for rid: Variant in news.versions[pid]:
			known[pid][rid] = true
	# Nobody in two places: on the book (indoors) and out at a spot at once.
	for id: StringName in t.day_folk:
		if t.folk.book.has(id) and t.folk.state.get(id) == &"in":
			fail(t, "two_places", "%s is on the book (%s) and out at a spot" % [id, t.folk.book.row(id)])
		if t.dead.has(id) and not String(t.loc.get(id, {}).get("area", "gone")) in ["gone"]:
			fail(t, "dead_walk", "%s is dead and placed at %s" % [id, t.loc[id].area])
	# Regard within bounds, once an hour.
	if is_equal_approx(fmod(h, 1.0), 0.0):
		for id: StringName in t.day_folk:
			if t.dead.has(id):
				continue
			var o: Dictionary = t.folk.regard.opinions(id)
			for k: String in ["trust", "liking", "respect"]:
				if float(o[k]) < -1.0 or float(o[k]) > 1.0:
					fail(t, "regard_bounds", "%s's %s is %.2f" % [id, k, o[k]])
			if float(o.fear) < 0.0 or float(o.fear) > 1.0:
				fail(t, "regard_bounds", "%s's fear is %.2f" % [id, o.fear])


func _new_version(t: RefCounted, pid: StringName, rid: int, v: Dictionary, turn: bool) -> void:
	var news: TownNews = t.folk.news
	var r := news.record(rid)
	if t.dead.has(pid):
		fail(t, "dead_learn", "%s, dead, has a new version of record %d (%s)" % [pid, rid, r.get("what", "")])
		return
	if r.is_empty():
		fail(t, "no_record", "%s has a version of record %d, which doesn't exist" % [pid, rid])
		return
	var how := String(v.get("how", ""))
	if how in ["saw", "heard"]:
		var who_sensed: Dictionary = sensed_ids.get(rid, {})
		if not who_sensed.has(pid) and not who_sensed.has(&"*"):
			fail(t, "sensed_unseen", "%s %s record %d (%s of %s by %s) but the world had him unable to: at %s" % [
				pid, how, rid, r.what, r.whom, r.who, t.loc.get(pid, {}).get("area", "?")])
		return
	if how == "told":
		var by := StringName(String(v.get("by", "")))
		if by == &"":
			fail(t, "told_by_nobody", "%s was told record %d by nobody" % [pid, rid])
			return
		# (Within a step men tell on what they were just told: the teller holds it now, no later than him.)
		var tv := news.version_of(by, rid)
		if tv.is_empty() or int(tv.frame) > int(v.frame):
			fail(t, "news_early", "%s was told record %d by %s, who doesn't hold it (or got it after)" % [pid, rid, by])
			return
		var rk := "%s|%d" % [pid, rid]
		var days: Dictionary = _retold.get(rk, {})
		days[t.day] = true
		_retold[rk] = days
		if days.size() == 3:
			t._odd("retold", "%s has been told record %d (%s) afresh on three days: small news fades overnight and its witness tells it again" % [pid, rid, r.what])
		if turn:
			return  # overnight: the big news reaches everyone (TownNews.overnight)
		var la := String(t.loc.get(pid, {}).get("area", ""))
		var lb := String(t.loc.get(by, {}).get("area", ""))
		if la != lb and t.folk.data.get("doctor_room") == null:
			fail(t, "told_apart", "%s was told record %d by %s from another place (%s / %s)" % [pid, rid, by, la, lb])


## Who could have sensed a shooting (the stand-in world's witnesses and hearers) and the record it made.
func sensed_by(rid: int, ids: Array) -> void:
	var s: Dictionary = sensed_ids.get(rid, {})
	for id: Variant in ids:
		s[StringName(String(id))] = true
	sensed_ids[rid] = s


func sensed(t: RefCounted, saw: Array, heard: Array, _by: StringName, _whom: StringName) -> void:
	var news: TownNews = t.folk.news
	if news.records.is_empty():
		return
	# The shots' record and the man-down record it may have joined: the newest few.
	for i in range(maxi(0, news.records.size() - 2), news.records.size()):
		sensed_by(int(news.records[i].id), saw + heard)


## A deed of Harlan's whose witnesses the game's own Senses calls (via the lab's `sees`) picked: those
## the lab's world says saw him are allowed (and the man it was done to, and `men` the verb names).
func allow_seen(t: RefCounted, rid: int, area: String) -> void:
	var ids: Array = []
	for id: StringName in t.day_folk:
		if t.sees(id, HARLAN) or String(t.loc.get(id, {}).get("area", "")) == area:
			ids.append(id)
	sensed_by(rid, ids)


# --- Lines ---------------------------------------------------------------------------------------

func line(t: RefCounted, speaker: StringName, id: String, text: String, area: String, hearers: Array) -> void:
	if speaker != HARLAN and t.dead.has(speaker):
		fail(t, "dead_talk", "%s, dead, said %s" % [speaker, id])
	if speaker != HARLAN and not t.awake(speaker):
		fail(t, "asleep_talk", "%s, asleep or away (%s), said %s" % [speaker, t.loc.get(speaker, {}).get("area", "?"), id])
	if text.strip_edges() == "":
		fail(t, "empty_line", "%s said %s with no words" % [speaker, id])
	elif text.contains("{") or text.contains("}"):
		fail(t, "slot_unfilled", "%s said %s: \"%s\"" % [speaker, id, text])
	elif text.contains("  ") or text.begins_with(" "):
		fail(t, "slot_blank", "%s said %s with a slot filled with nothing: \"%s\"" % [speaker, id, text])
	for h: Variant in hearers:
		var k := "%s|%s|%s" % [h, id, text]
		if heard_today.has(k):
			t.agg.heard_twice = int(t.agg.heard_twice) + 1
			fail(t, "heard_twice", "%s heard %s twice today (now from %s at %s, first from %s)" % [h, id, speaker, area, heard_today[k]])
		else:
			heard_today[k] = "%s at %.2f" % [speaker, t.hour]
	var _u := area


# --- The day ---------------------------------------------------------------------------------------

## The day's kind against what happened: uneasy after a sensed, unstoried killing or shooting the
## day before (and only then), Sunday on the calendar's week day.
func day_kind(t: RefCounted, d: int) -> void:
	heard_today = {}
	var kind := String(t.today.kind)
	var cal: Array = (t.folk.data.get("calendar", {}) as Dictionary).get("kinds", [])
	var expect_sunday := false
	var expect_payday := false
	for k: Dictionary in cal:
		if String(k.id) == "sunday" and k.has("week_day"):
			expect_sunday = posmod(d, 7) == int(k.week_day)
		if String(k.id) == "payday" and k.has("every"):
			expect_payday = posmod(d - int(k.get("first", 0)), int(k.every)) == 0
	if expect_sunday and kind != "sunday":
		fail(t, "day_kind", "day %d should be a Sunday, is %s" % [d, kind])
	if not expect_sunday and expect_payday and kind != "payday":
		fail(t, "day_kind", "day %d should be payday, is %s" % [d, kind])
	var truth := ""
	for r: Dictionary in t.folk.news.records:
		if int(r.day) != d - 1 or r.story or r.get("rough", false):
			continue
		for pid: Variant in t.folk.news.versions:
			var v: Dictionary = (t.folk.news.versions[pid] as Dictionary).get(int(r.id), {})
			var k := String(TownNews.kind_of(v))
			if k in ["killing", "shooting"] and (truth == "" or k == "killing"):
				truth = k
	if not expect_sunday and not expect_payday:
		if truth != "" and kind != "uneasy":
			fail(t, "day_kind", "day %d follows a %s the town knew of, but it's %s" % [d, truth, kind])
		if truth == "" and kind == "uneasy":
			var why := ""
			for e: Array in t.agg.deaths:
				if int(e[0]) == d - 1 or int(e[0]) == d - 2:
					why = " (%s died of %s on day %d)" % [e[2], e[3], e[0]]
			fail(t, "day_kind", "day %d is uneasy with no killing or shooting the day before%s; news.yesterday=%s" % [
				d, why, StoryState.get_fact("news.yesterday", "")])
	_day_bands = {}
	for id: StringName in t.day_folk:
		_day_bands[id] = String(t.folk.regard.band(id))


func end_of_day(t: RefCounted, d: int) -> void:
	# Whose view of Harlan moved today, and why (the chronicle's).
	for id: StringName in t.day_folk:
		if t.dead.has(id):
			continue
		var b := String(t.folk.regard.band(id))
		if _day_bands.has(id) and String(_day_bands[id]) != b:
			t.today.moved.append([String(id), String(_day_bands[id]), b])
	_incident_tally(t, d)
	# Each man's day, counted: hours out, places, men met.
	for id: StringName in t.day_folk:
		var pd: Dictionary = t.agg.people_days.get(String(id), {"days": 0, "dead_days": 0})
		t.agg.people_days[String(id)] = pd
		if t.dead.has(id):
			pd.dead_days = int(pd.dead_days) + 1
		else:
			pd.days = int(pd.days) + 1


## Each man's first knowing of each record of a man down: by event x tie x how known x when (the line
## demand's incident table). Counted the first day he holds it.
var _counted := {}


func _incident_tally(t: RefCounted, d: int) -> void:
	var news: TownNews = t.folk.news
	for pid: Variant in news.versions:
		for rid: Variant in news.versions[pid]:
			var k := "%s|%s" % [pid, rid]
			if _counted.has(k):
				continue
			_counted[k] = true
			var r := news.record(int(rid))
			var v: Dictionary = news.versions[pid][rid]
			var ev := String(TownNews.kind_of(v))
			if ev == "":
				continue
			var whom := String(r.get("whom", ""))
			var tie: String = t.call(&"tie", StringName(String(pid)), StringName(whom)) if whom != "" else "none"
			var how := String(v.how)
			if how == "told":
				var tv: Dictionary = news.version_of(StringName(String(v.by)), int(rid))
				how = "told_firsthand" if String(tv.get("how", "")) == "saw" else "told_thirdhand"
			var when := "same_day" if int(r.day) == d else ("next_day" if int(r.day) == d - 1 else "days_after")
			if bool(r.story):
				ev += ".story"
			if whom == String(pid):
				continue
			t._count(t.agg.demand, "incident|%s|%s|%s|%s" % [ev, tie, how, when])


# --- Verbs, acts, incidents, regard ----------------------------------------------------------------------

func opinions(t: RefCounted, men: Array) -> Dictionary:
	var out := {}
	for id: Variant in men:
		out[id] = t.folk.regard.opinions(StringName(String(id)))
		out[id]["_view"] = String(t.folk.regard.view(StringName(String(id))))
		# The deeds he keeps (TownRegard._keep's counts): one kept at a bound (trust -1, fear 1, a town that
		# holds Harlan a killer) moves no number, but regard took it (#1433 merge 5: half the draws "unanswered").
		var kept := 0.0
		var mine: Dictionary = t.folk.regard.deeds.get(StringName(String(id)), {})
		for k: String in mine:
			if k.begins_with("_n_"):
				kept += float(mine[k])
		out[id]["_kept"] = kept
	return out


## Did anyone's regard move, and each the way the verb's dial says (or held at a bound)?
func regard_moved(t: RefCounted, v: String, before: Dictionary, after: Dictionary) -> bool:
	var dial: Dictionary = ((t.folk.data.regard as Dictionary).get("deeds", {}) as Dictionary).get(_dial_of(v), {})
	var moved := false
	for id: Variant in before:
		var a: Dictionary = before[id]
		var b: Dictionary = after.get(id, a)
		var view_moved: bool = a.get("_view", "") != b.get("_view", "")
		if float(b.get("_kept", 0.0)) > float(a.get("_kept", 0.0)):
			moved = true  # kept, held at a bound
		for k: String in ["trust", "fear", "liking", "respect"]:
			var dv := float(b[k]) - float(a[k])
			if absf(dv) < 0.0001:
				continue
			moved = true
			if dial.has(k) and not view_moved and signf(dv) != signf(float(dial[k])):
				fail(t, "regard_wrong_way", "%s's %s went %+.3f after %s (its dial %+.3f)" % [id, k, dv, v, float(dial[k])])
	return moved


static func _dial_of(v: String) -> String:
	match v:
		"shoot_wound", "shoot_kill":
			return "shoot_at"
		"shoot_air":
			return "fired"
		"drank":
			return "drunk"
		"bought_round":
			return "round"
		"called_cheat_true":
			return "cheat_true"
		"called_cheat_false":
			return "cheat_false"
		"stood_sarge":
			return "stood_sarge"
		"jail_sarge":
			return "jailed_sarge"
		"nod":
			return "took_it"
		"shake":
			return "shook_off"
		"let_go_sarge":
			return "let_go_sarge"
		"drunk_tank":
			return "jailed_drunk"
		"arrest":
			return "arrest_man"
		"take_to_jail":
			return "jailed"
		"let_go":
			return "let_go_man"
		"look_away", "ignored_crime":
			return "looked_away"
	return v


func verb(t: RefCounted, v: String, spoke: bool, moved: bool, news_new: bool, men: Array) -> void:
	if not spoke and not moved and not news_new and not men.is_empty():
		fail(t, "verb_unanswered", "%s with %d men by (%s): no line, no news, no regard moved" % [v, men.size(), ", ".join(men.map(func(x: Variant) -> String: return String(x)))])


func act(t: RefCounted, d: int, a: Dictionary) -> void:
	if not Missions.ready(a, d):
		fail(t, "act_early", "act %s came up on day %d with its facts or day not standing" % [a.get("id", "?"), d])


func incident(t: RefCounted, what: String, whom: StringName, _who: StringName, seen_by: Array, got_news: bool) -> void:
	var news: TownNews = t.folk.news
	if got_news and not news.records.is_empty():
		var r: Dictionary = news.records[-1]
		var ids: Array = seen_by.duplicate()
		for id: StringName in t.day_folk:
			if String(t.loc.get(id, {}).get("area", "")) == String(t.loc.get(whom, {}).get("area", "-")):
				ids.append(id)
		sensed_by(int(r.id), ids)
	var _u := what
