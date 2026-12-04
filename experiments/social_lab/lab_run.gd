extends RefCounted
## The social lab's runs (#1423): a town for a seed, run for N days (`run`), and the save check
## (`save_check`): the same town saved mid-day and loaded into a fresh one must go on the same.

const Town := preload("res://experiments/social_lab/lab_town.gd")
const Scen := preload("res://experiments/social_lab/lab_scenarios.gd")
const Checks := preload("res://experiments/social_lab/lab_checks.gd")


static func make(s: int, parent: Node) -> RefCounted:
	var t: RefCounted = Town.new(s, parent)
	t.scen = Scen.new()
	t.checks = Checks.new()
	return t


## One seed, `days` days: {seed, days, agg, detail, fails, static}.
static func run(s: int, days: int, parent: Node) -> Dictionary:
	var t := make(s, parent)
	var t0 := Time.get_ticks_msec()
	t.run(days)
	var out := {"seed": s, "days": days, "ms": Time.get_ticks_msec() - t0, "agg": t.agg, "detail": t.detail,
			"fails": t.checks.fails, "static": static_checks(), "areas": t.areas.keys(), "people": t.day_folk,
			"facts": StoryState.to_dict(), "prof_ms": _ms(t.prof), "records": t.folk.news.records.size(),
			"versions": t.folk.news.versions.values().reduce(func(a: int, v: Dictionary) -> int: return a + v.size(), 0)}
	t.close()
	return out


## What doesn't need a run: an act whose facts no act sets, a line in the script nobody can say.
static func static_checks() -> Dictionary:
	var sets := {}
	for a: Dictionary in Missions.acts():
		for k: String in a.get("sets", []):
			sets[k] = String(a.id)
	var never: Array = []
	for a: Dictionary in Missions.acts():
		for k: String in (a.get("needs", {}) as Dictionary):
			var f := k.trim_prefix("!")
			if k.begins_with("!") or f.begins_with("news.") or f.begins_with("death."):
				continue
			if not sets.has(f):
				never.append("%s needs %s, which no act sets" % [a.id, f])
		for k: String in (a.get("days_after", {}) as Dictionary):
			if not sets.has(k):
				never.append("%s waits on %s's day, which no act sets" % [a.id, k])
	return {"acts_never": never}


static func _ms(p: Dictionary) -> Dictionary:
	var out := {}
	for k: String in p:
		out[k] = int(p[k] / 1000)
	return out


# --- Save and load ----------------------------------------------------------------------------------

## What the game's save keeps of the town's minds (SaveGame: the story and ValleyFolk.save_dict), and the
## lab's own world (its seed's draws, the dead, Harlan, the day's plan) beside it.
static func snapshot(t: RefCounted) -> Dictionary:
	return {"story": StoryState.to_dict(), "folk": t.folk.save_dict(),
			"lab": {"rng": t.rng.state, "dead": t.dead.duplicate(true), "day": t.day, "steps": t.steps, "plan": t.scen.plan.duplicate(true),
				"played": t.scen.played.duplicate(), "walk": t.today.get("walk", {}).duplicate(), "outsiders": t.scen._outsiders.keys(),
				"jibed": t.scen._jibed_day, "known": t.checks.known.duplicate(true), "last_area": t._last_area.duplicate(),
				"ages": t._ages.duplicate(), "heard_today": t.checks.heard_today.duplicate()},
			# What the game's save leaves out, each to put back on its own to see which one a load misses.
			"extra": {"legs": t.folk._legs.duplicate(true), "barks": t.folk.barks.to_dict(), "news_rng": t.folk.news._rng.state,
				"said_n": t.folk._said_n.duplicate(), "run_seed": t.folk.run_seed, "news_said": t.folk.news._said.duplicate(),
				"drunk": {"news_day": t.folk.drunk._news_day, "met": t.folk.drunk.met, "met_s": t.folk.drunk._met_s,
					"away": t.folk.drunk._away, "last_jibe_s": t.folk.drunk.last_jibe_s}}}


## A fresh town given the snapshot as a load would (FolkSave.load_dict's calls for the minds; their
## bodies are tokens, rebuilt), plus the `extras` named.
static func restore(t: RefCounted, snap: Dictionary, extras: Array) -> void:
	StoryState.restore(snap.story)
	var d: Dictionary = snap.folk
	var f: ValleyFolk = t.folk
	f.gone_for_good = (d.gone_for_good as Dictionary).duplicate()
	f.kept_out = (d.kept_out as Dictionary).duplicate()
	if not (d.get("news", {}) as Dictionary).is_empty():
		f.news.load_dict(d.news)
	f._news_day = int(d.get("news_day", -1))
	f.regard.load_dict(d.get("regard", {}))
	f.overheard.load_dict(d.get("overheard", {}))
	f.drunk.from_dict(d.get("drunk", {}))
	f.manners.from_dict(d.get("manners", {}))  # (#1274)
	f.kept = (d.get("kept", {}) as Dictionary).duplicate(true)
	for id: Variant in d.state:
		f.state[id] = d.state[id]
	f.book.rows = (d.book as Dictionary).duplicate(true)
	var lab: Dictionary = snap.lab
	t.rng.state = int(lab.rng)
	t.dead = (lab.dead as Dictionary).duplicate(true)
	for id: Variant in t.dead:
		t._token(StringName(String(id))).physiology.alive = false
	t.scen.plan = (lab.plan as Array).duplicate(true)
	t.scen.played = (lab.played as Dictionary).duplicate()
	t.scen._jibed_day = int(lab.jibed)
	t.steps = int(lab.steps)
	t.checks.known = (lab.known as Dictionary).duplicate(true)
	t._last_area = (lab.last_area as Dictionary).duplicate()
	t._ages = (lab.ages as Dictionary).duplicate()
	t.checks.heard_today = (lab.heard_today as Dictionary).duplicate()
	var x: Dictionary = snap.extra
	if extras.has("legs"):
		f._legs = (x.legs as Dictionary).duplicate(true)
	if extras.has("barks"):
		f.barks.from_dict(x.barks)
	if extras.has("news_rng"):
		f.news._rng.state = int(x.news_rng)
	if extras.has("said_n"):
		f._said_n = (x.said_n as Dictionary).duplicate()
	if extras.has("news_said"):
		f.news._said = (x.news_said as Dictionary).duplicate()
	if extras.has("drunk"):
		f.drunk._news_day = int(x.drunk.news_day)
		f.drunk.met = bool(x.drunk.met)
		f.drunk._met_s = float(x.drunk.met_s)
		f.drunk._away = float(x.drunk.away)
		f.drunk.last_jibe_s = float(x.drunk.last_jibe_s)


## What happened, step by step, to compare two towns by: the lines said and each man's news.
static func trace_of(t: RefCounted) -> String:
	var lines: Array = []
	for l: Array in t.today.get("lines", []):
		lines.append("%s %s %s" % [l[0], l[1], l[2]])
	var vs: Array = []
	for pid: Variant in t.folk.news.versions:
		for rid: Variant in t.folk.news.versions[pid]:
			var v: Dictionary = t.folk.news.versions[pid][rid]
			vs.append("%s:%s:%s:%s:%s" % [pid, rid, v.how, v.who, v.wrong])
	vs.sort()
	var where: Array = []
	for id: StringName in t.day_folk:
		where.append("%s@%s" % [id, t.loc.get(id, {}).get("area", "")])
	return "%s | %s | %s" % [" ; ".join(lines), ",".join(vs), ",".join(where)]


## Seed `s` run to day `d`'s step `k` (5:00 + k/4 h), saved; then on to the end of day d+1 both ways:
## the same town carried on, and a fresh town loaded from the save (with each of the extras the game's
## save leaves out, and with all of them). {first divergence by what was put back}.
static func save_check(s: int, d: int, k: int, parent: Node) -> Dictionary:
	var n := int(24.0 / Town.STEP_H)
	var a := make(s, parent)
	if d > 1:
		a.run(d - 1)
	a.run_day(d, 0, k)
	var snap := snapshot(a)
	var ta := _carry_on(a, d, k, n)
	a.close()
	var out := {"seed": s, "day": d, "step": k}
	for extras: Array in [[], ["legs"], ["barks"], ["news_rng"], ["said_n"], ["news_said"], ["drunk"], ["legs", "barks", "news_rng", "said_n", "news_said", "drunk"]]:
		var b := make(s, parent)
		# The fresh town stands where the saved one did at the step's start (its day's begun, its plan given).
		b.set_clock(d, 5.0 + k * Town.STEP_H)
		b.today = {"day": d, "kind": String(b.folk.day_kind(d)), "events": [], "lines": [], "told": [], "people": {}, "moved": [], "odd": [], "fail": [],
				"walk": snap.lab.walk}
		restore(b, snap, extras)
		var tb := _carry_on(b, d, k, n)
		b.close()
		out["+".join(extras) if not extras.is_empty() else "game_save"] = _diverge(ta, tb)
	return out


static func _carry_on(t: RefCounted, d: int, k: int, n: int) -> Array:
	var tr: Array = []
	for i in range(k, n):
		t.today.lines = []
		t.step_at(d, 5.0 + i * Town.STEP_H)
		tr.append("d%d %.2f %s" % [d, 5.0 + i * Town.STEP_H, trace_of(t)])
	t._end_day(d)
	t._begin_day(d + 1)
	for i in n:
		t.today.lines = []
		t.step_at(d + 1, 5.0 + i * Town.STEP_H)
		tr.append("d%d %.2f %s" % [d + 1, 5.0 + i * Town.STEP_H, trace_of(t)])
	return tr


static func _diverge(a: Array, b: Array) -> String:
	for i in mini(a.size(), b.size()):
		if a[i] != b[i]:
			var x := String(a[i])
			var y := String(b[i])
			var j := 0
			while j < mini(x.length(), y.length()) and x[j] == y[j]:
				j += 1
			return "differs at %s: carried on '...%s' / loaded '...%s'" % [x.substr(0, 10), x.substr(maxi(0, j - 40), 160), y.substr(maxi(0, j - 40), 160)]
	return "same"
