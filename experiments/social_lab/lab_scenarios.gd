extends RefCounted
## The social lab's scenario generators (#1423), seeded: a stand-in Harlan's day (where he walks, what
## he does: every verb, at any hour and place, with whoever's there), the missions' facts in the order
## the table allows them (Missions.ready, each act's `sets` given values the game's own conditions
## test for), and incidents (a man shot, killed, dying of nothing anyone did, a fight, a theft, an
## arrest, a fire, the train). Every deed goes in by the game's own door (Events, TownNews, TownRegard,
## TownDrunk), so what answers it is the game's.

const HARLAN := &"harlan"
const Town := preload("res://experiments/social_lab/lab_town.gd")
const Tokens := preload("res://experiments/social_lab/lab_tokens.gd")

## Harlan's verbs: how the game takes each in (`via`), or `missing` where it has none yet (listed, not
## invented). `where`: the area it needs (hall: the saloon's room), `target`: a man there to do it to.
const VERBS := {
	"shove": {"via": "deed", "target": true},
	"kick": {"via": "deed", "target": true},
	"shoot_wound": {"via": "shoot", "target": true},
	"shoot_kill": {"via": "shoot", "target": true},
	"shoot_air": {"via": "shoot", "target": false},
	"draw": {"via": "deed", "target": true},
	"aim_at": {"via": "deed", "target": true},
	"drank": {"via": "bar", "verb": "drunk", "where": "hall:saloon"},
	"bought_round": {"via": "bar", "verb": "round", "where": "hall:saloon"},
	"won_pot": {"via": "table", "where": "hall:saloon"},
	"bluff_called": {"via": "table", "where": "hall:saloon"},
	"called_cheat_true": {"via": "table", "verb": "cheat_true", "where": "hall:saloon"},
	"called_cheat_false": {"via": "table", "verb": "cheat_false", "where": "hall:saloon"},
	"warned_earl": {"via": "night"},
	"sat_still": {"via": "night"},
	"grabbed_cody": {"via": "night"},
	"nod": {"via": "drunk"},
	"shake": {"via": "drunk"},
	"stood_sarge": {"via": "drunk", "verb": "drink"},
	"jail_sarge": {"via": "drunk", "verb": "jail"},
	"let_go_sarge": {"via": "drunk", "verb": "let_go"},
	"arrest": {"via": "arrest", "target": true},
	"helped": {"via": "missing", "why": "no general help verb (only No Law's carry of Earl, an act)"},
	"cheated_at_cards": {"via": "table", "verb": "cheated", "where": "hall:saloon"},
	"shot_the_wall": {"via": "hole", "where": "hall:saloon"},
	"ignored_crime": {"via": "law", "verb": "ignored_crime"},
	"look_away": {"via": "law", "verb": "looked_away"},
	"detain": {"via": "missing", "why": "no detain short of the arrest of a man who's given up"},
	"drunk_tank": {"via": "law", "verb": "jailed_drunk", "where": "hall:saloon"},
	"take_to_jail": {"via": "law", "verb": "jailed", "target": true},
	"let_go": {"via": "law", "verb": "let_go", "where": "lot:jail"},
	# The manners list (#1274, TownManners): each row broken by Harlan in the saloon's room.
	"sat_earls_chair": {"via": "manners", "row": "earls_chair", "where": "hall:saloon"},
	"sat_empty_chair": {"via": "manners", "row": "empty_chair", "where": "hall:saloon"},
	"knocked_chair": {"via": "manners", "row": "chair_knocked", "where": "hall:saloon"},
	"tracked_mud": {"via": "manners", "row": "tracked", "where": "hall:saloon"},
	"took_bar_spot": {"via": "manners", "row": "bar_spot", "where": "hall:saloon"},
	"stared": {"via": "manners", "row": "stare", "target": true},
	"broke_furniture": {"via": "manners", "row": "wreck", "where": "hall:saloon"},
	"carried_earl": {"via": "manners", "row": "kindness", "where": "hall:saloon"},
}

## Incidents the town can have, and whether the game's news takes them in.
const INCIDENTS := ["shot", "killed", "died", "fight", "theft", "arrest", "fire", "train"]
const NEWS_HAS := {"shot": true, "killed": true, "died": true, "fight": true, "theft": false, "arrest": false, "fire": false, "train": false}

var plan: Array = []
var played := {}
var values := {}
var _jibed_day := -1


func _init() -> void:
	values = fact_values()


## Every value the game's own conditions test each fact for (missions.json, valley_folk.json, the
## town's script, the moments): what a fact may be set to. A fact nothing tests: true.
static func fact_values() -> Dictionary:
	var out := {}
	var files: Array[String] = ["res://config/missions.json", "res://config/valley_folk.json", "res://config/town_script.json"]
	for f: String in DirAccess.get_files_at("res://config/moments"):
		if f.ends_with(".json"):
			files.append("res://config/moments/" + f)
	for path: String in files:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		_walk(d, out)
	return out


static func _walk(d: Variant, out: Dictionary) -> void:
	if d is Array:
		for x: Variant in d:
			_walk(x, out)
	elif d is Dictionary:
		for k: Variant in d:
			var key := String(k)
			var v: Variant = d[k]
			if key.count(".") >= 1 and not key.begins_with("_") and not key.contains(" ") and key.length() < 40:
				var fk := key.trim_prefix("!")
				var vs: Array = []
				if v is Array:
					vs = v
				elif v is Dictionary and (v as Dictionary).has("not"):
					vs = (v["not"] as Array) if v["not"] is Array else [v["not"]]
				elif not v is Dictionary:
					vs = [v]
				for x: Variant in vs:
					if (x is String and x != "*") or x is bool or x is float or x is int:
						var have: Array = out.get(fk, [])
						if not have.has(x):
							have.append(x)
						out[fk] = have
			_walk(v, out)


# --- A day's plan ---------------------------------------------------------------------------------

func plan_day(t: RefCounted, d: int) -> void:
	var r: RandomNumberGenerator = t.rng
	plan = []
	# The acts the table has ready today, at their hours (Missions: the slice's order).
	for a: Dictionary in Missions.acts():
		var id := String(a.id)
		if played.has(id) or String(a.get("by", "")) in ["flag", "free"]:
			continue
		if not Missions.ready(a, d):
			continue
		var hs: Array = a.get("hours", [])
		var h := float(hs[0]) + 0.5 if hs.size() >= 2 else 9.0
		if h < 5.0:
			h += 24.0
		plan.append({"h": h, "kind": "act", "id": id})
	# Harlan's verbs: none to three a day, any hour.
	for i in r.randi_range(0, 3):
		var verbs := VERBS.keys()
		var v: String = verbs[r.randi() % verbs.size()]
		if String(VERBS[v].via) == "night":
			continue  # (No Law's night verbs come with the act)
		var night := String(VERBS[v].get("where", "")) == "hall:saloon"
		plan.append({"h": r.randf_range(19.5, 25.5) if night else r.randf_range(7.0, 26.0), "kind": "verb", "verb": v})
	# An incident one day in ten or so.
	if r.randf() < 0.1:
		plan.append({"h": r.randf_range(6.0, 27.0), "kind": "incident", "what": INCIDENTS[r.randi() % INCIDENTS.size()]})
	# The undertaker finds a man nobody saw die, from six the next morning (ValleyFolk._dead_step).
	for id: StringName in t.dead:
		if not t.dead[id].get("found", false):
			plan.append({"h": 6.0, "kind": "found", "id": id})
	plan.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.h) < float(y.h))
	# Where Harlan walks: an hour at a time, the saloon most evenings, away some of the day.
	var walk := {}
	var cur := ""
	for hh in range(5, 29):
		if cur == "" or r.randf() < 0.45:
			if r.randf() < 0.2:
				cur = "away"
			elif hh >= 18 and r.randf() < 0.5 and t.harlan_pool.has("hall:saloon"):
				cur = "hall:saloon"
			else:
				cur = t.harlan_pool[r.randi() % t.harlan_pool.size()]
		walk[hh] = cur
	t.today["walk"] = walk


func place_you(t: RefCounted, _d: int, h: float) -> void:
	var hh := int(floor(h if h >= 5.0 else h + 24.0))
	var a := String((t.today.get("walk", {}) as Dictionary).get(hh, "away"))
	if a == "away":
		t.you = {"area": "away", "away": true, "indoors": true, "pos": Vector3(0, -500, 0), "do": "away"}
	else:
		var w: Dictionary = (t.areas[a] as Dictionary).duplicate()
		w["do"] = "about"
		t.you = w
	t.harlan.position = t.you.pos


## What's due this step.
func due(t: RefCounted, d: int, h: float) -> void:
	var hh := h if h >= 5.0 else h + 24.0
	while not plan.is_empty() and float(plan[0].h) < hh + Town.STEP_H:
		var e: Dictionary = plan.pop_front()
		match String(e.kind):
			"act":
				_act(t, d, String(e.id))
			"verb":
				verb(t, String(e.verb))
			"incident":
				incident(t, String(e.what))
			"found":
				_found(t, StringName(String(e.id)))


# --- The missions' facts -----------------------------------------------------------------------------

func _act(t: RefCounted, d: int, id: String) -> void:
	var a := Missions.act(StringName(id))
	t.checks.call(&"act", t, d, a)
	if not Missions.ready(a, d):
		return
	played[id] = d
	var set_: Dictionary = {}
	for k: String in a.get("sets", []):
		var vs: Array = values.get(k, [true])
		var wanted := _needed_values(k)
		if not wanted.is_empty() and t.rng.randf() < 0.85:
			vs = wanted
		var v: Variant = vs[t.rng.randi() % vs.size()]
		StoryState.set_fact(k, v, d, t.hour)
		set_[k] = v
	t.event("act", {"id": id, "sets": set_})
	t._count(t.agg.acts, id)
	match id:
		"no_law_night":
			# The murder: Cody shoots Earl at the card table (a story record: it travels, isn't spoken).
			if t.day_folk.has(&"earl") and not t.dead.has(&"earl"):
				_put_at(t, &"earl", "hall:saloon")
				shoot(t, &"cody", &"earl", true, 1)
			var men := bodies_in(t, "hall:saloon")
			# One of the night's answers (or none: he wasn't at the table), as a player gives one.
			var night_v: String = ["warned_earl", "sat_still", "grabbed_cody", "threw_at_cody", ""][t.rng.randi() % 5]
			for v: String in [night_v]:
				if v != "":
					var n0: int = t.folk.news.records.size()
					t.folk.news.night(StringName(v), men, t.areas.get("hall:saloon", {}).get("pos", Vector3.ZERO))
					for i in range(n0, t.folk.news.records.size()):
						t.checks.call(&"allow_seen", t, int(t.folk.news.records[i].id), "hall:saloon")
					t.event("verb", {"verb": v, "via": "night", "where": "hall:saloon", "news": t.folk.news.records.size() > n0})


## The values a later act's `needs` asks of fact `k` (so the story goes on most runs; the rest test the
## values that stop it).
static func _needed_values(k: String) -> Array:
	var out: Array = []
	for a: Dictionary in Missions.acts():
		var n: Dictionary = a.get("needs", {})
		if n.has(k):
			var w: Variant = n[k]
			for x: Variant in (w as Array if w is Array else [w]):
				if not x is Dictionary and not (x is String and x == "*") and not out.has(x):
					out.append(x)
	return out


func _put_at(t: RefCounted, id: StringName, area: String) -> void:
	var w: Dictionary = (t.areas.get(area, {}) as Dictionary).duplicate()
	if w.is_empty():
		return
	t.loc[id] = w
	t._token(id).position = w.pos


func _found(t: RefCounted, id: StringName) -> void:
	if not t.dead.has(id) or t.dead[id].get("found", false) or id == &"earl":
		return  # (Earl keeps No Law's own way: the morning's)
	t.dead[id]["found"] = true
	if t.folk.news.known_down(id):
		return
	# As ValleyFolk._dead_step does when the undertaker comes on him: he's seen him now.
	var und := StringName(String((t.folk.data.get("dead", {}) as Dictionary).get("undertaker", "undertaker")))
	if t.dead.has(und):
		return
	t.folk.news.found(und, id, true, t._token(id).position)
	if String(t.dead[id].cause) != "shot":
		t._odd("natural_death_killing", "%s died of %s; the undertaker's finding him made it a %s in the news (TownNews.found)" % [
			id, t.dead[id].cause, t.folk.news._record_of(id).what])
	t.checks.call(&"sensed_by", int(t.folk.news._record_of(id).id), [und])
	t.event("found", {"who": String(id), "by": String(und)})


# --- Harlan's verbs ------------------------------------------------------------------------------

func bodies_in(t: RefCounted, area: String) -> Array:
	var out: Array = []
	for id: StringName in t.in_area(area, false):
		out.append(t._token(id))
	return out


func _target(t: RefCounted) -> StringName:
	var here: Array[StringName] = t.in_area(String(t.you.get("area", "")), false)
	here.erase(TownDrunk.ID)
	if here.is_empty():
		return &""
	return here[t.rng.randi() % here.size()]


## Harlan cheats at the cards (#1483): no bodies, so each man sat sees it by the game's own rules (TableCheat)
## at a lit table across from him, his eyes on the deal; those who do answer by the game's ladder (a word,
## the hand thrown in, the pot back, called out loud, a hand to his gun: its line said), and it goes in as
## ValleyFolk._on_table_deed hands it on. Seen by nobody, nothing.
func _cheated(t: RefCounted, seated: Array, at: Vector3) -> bool:
	var data: Dictionary = CardGame.data_file()
	var d: Dictionary = data.get("you_cheat", {})
	var form := "bottom" if t.rng.randf() < 0.5 else "palm"
	var pot: int = t.rng.randi_range(3, 14)
	var noticed: Array = []
	var best := -1
	var top: HumanBody = null
	for m: HumanBody in seated:
		var row: Dictionary = (d.get("man", {}) as Dictionary).duplicate()
		row.merge((d.get("men", {}) as Dictionary).get(String(m.person_id), {}), true)
		var c := TableCheat.chance(d, form, t.rng.randf_range(5.0, 60.0), 20.0, 1.3, float(row.get("eye", 0.5)), float(row.get("drink", 0.0)), 0.0)
		if t.rng.randf() >= c:
			continue
		noticed.append(m)
		var temper := float(row.get("temper", 0.4))
		var warmth := TownRegard.warmth(t.folk.regard.opinions(m.person_id))
		var times := int(float((t.folk.regard.deeds.get(m.person_id, {}) as Dictionary).get("_n_cheated", 0.0)) / 2.0)
		var r := TableCheat.rung(d, TableCheat.score(d, temper, 0.5, pot, warmth, times), temper, pot)
		if r > best:
			best = r
			top = m
	if top == null:
		return false
	var ans := TableCheat.ANSWERS[best]
	var kind := {&"look": "", &"word": "cheat_word", &"throw_in": "cheat_throw", &"pot_back": "cheat_pot", &"called": "cheat_called", &"gun": "cheat_gun"}[ans] as String
	var lines: Array = (data.get("lines", {}) as Dictionary).get(kind, [])
	# (CardGame._say's: not words one who'd hear him has heard today, #1426.)
	var who: Array = t.folk.barks.hearers(String(top.person_id))
	lines = lines.filter(func(l: Variant) -> bool: return not t.folk.barks.any_heard(who, TownBarks.key_of("card." + kind, String(l)), t.day))
	if not lines.is_empty():
		var said_l := String(lines[t.rng.randi() % lines.size()])
		t.folk.barks.hear(who, TownBarks.key_of("card." + kind, said_l), t.day)
		t.said(top.person_id, "card." + kind, said_l, "cards", HARLAN)
	var loud := best >= TableCheat.ANSWERS.find(&"called")
	for m: HumanBody in noticed:
		t.folk.regard.saw_harlan("cheated", at, t.harlan, m, [], true)
	if loud:
		t.folk.regard.saw_harlan("cheated_told", at, t.harlan, null, seated)
	t.folk.news.table(&"cheated", {"men": noticed, "by": top, "loud": loud, "table": seated}, at)
	return true


## Harlan does `v` where he is (with whoever's there). Logged with its answers.
func verb(t: RefCounted, v: String) -> void:
	var spec: Dictionary = VERBS.get(v, {"via": "missing"})
	var rec: Dictionary = t.agg.verbs.get(v, {"n": 0, "done": 0, "answered": 0, "lines": {}, "news": 0, "regard": 0, "no_target": 0,
			"missing": String(spec.get("why", "")) if spec.via == "missing" else ""})
	t.agg.verbs[v] = rec
	rec.n = int(rec.n) + 1
	if spec.via == "missing":
		return
	if t.you.get("away", false):
		rec.no_target = int(rec.no_target) + 1
		return
	if spec.has("where") and String(t.you.area) != String(spec.where):
		t.you = (t.areas.get(String(spec.where), t.you) as Dictionary).duplicate()
		t.harlan.position = t.you.pos
	if spec.via == "drunk":
		if not _sarge_here(t) and t.day_folk.has(TownDrunk.ID) and t.awake(TownDrunk.ID) and t.loc[TownDrunk.ID].has("at"):
			t.you = (t.areas[String(t.loc[TownDrunk.ID].area)] as Dictionary).duplicate()
			t.you["do"] = "about"
			t.harlan.position = t.you.pos
		jibe(t)
	var whom := &""
	if spec.get("target", false):
		if _target(t) == &"":
			_go_where_people_are(t)
		whom = _target(t)
		if whom == &"":
			rec.no_target = int(rec.no_target) + 1
			return
	var area := String(t.you.area)
	var men: Array[StringName] = t.in_area(area, false)
	var before: Dictionary = t.checks.call(&"opinions", t, men)
	var lines_before := int(t.agg.lines.size())
	var said_before := _said_n(t)
	var recs_before := int(t.folk.news.records.size())
	var at: Vector3 = t.you.pos
	match String(spec.via):
		"deed":
			var man: HumanBody = t._token(whom)
			Events.deed.emit(t.harlan, StringName(v), man, at)
			if v in ["shove", "kick"]:
				_shove_answers(t, whom)
			else:
				_react(t, "react.gun", 9.0)
		"shoot":
			if v == "shoot_air":
				shoot(t, HARLAN, &"", false, 1)
			else:
				Events.deed.emit(t.harlan, &"shoot_at", t._token(whom), at)
				shoot(t, HARLAN, whom, v == "shoot_kill", 2)
		"bar":
			var vb := StringName(String(spec.get("verb", v)))
			t.folk.news.bar(vb, bodies_in(t, area), at)
			t.folk.regard.saw_harlan(String(vb), at, t.harlan, null, bodies_in(t, area))
			# The barkeep's word as BarService says it: the drunk's by the picker (room_line), the round's
			# every time, in words those by haven't heard today if he has any (#1426).
			if men.has(&"barkeep"):
				var l := ""
				if vb == &"drunk":
					var p: Array = t.folk.barks.pick("bar.drunk", t.folk.bark_ctx(&"barkeep", t.tokens[&"barkeep"]), t.day, t.folk._ran)
					l = String(p[1]) if not p.is_empty() else ""
				else:
					l = String(t.folk.barks.words_said("barkeep", "bar." + String(vb), TownScript.seed_of("barkeep", v + str(t.steps)), t.day, {}, true))
				if l != "":
					t.said(&"barkeep", "bar." + String(vb), l, "bar", HARLAN)
			if vb == &"round":
				t.folk.drunk.round_bought(bodies_in(t, area))
		"table":
			var vb := StringName(String(spec.get("verb", v)))
			var seated: Array = []
			for id: StringName in men:
				if t.folk.spot(t.loc[id].get("at", "")).has("chair"):
					seated.append(t._token(id))
			if seated.is_empty():
				rec.no_target = int(rec.no_target) + 1
				return
			if vb == &"cheated":
				if not _cheated(t, seated, at):
					# Seen by nobody (#1483): nothing to answer; counted apart, as a verb with nobody to do it to.
					rec.unseen = int(rec.get("unseen", 0)) + 1
					rec.no_target = int(rec.no_target) + 1
					return
			else:
				var accused: HumanBody = seated[t.rng.randi() % seated.size()] if String(vb).begins_with("cheat") else null
				# As ValleyFolk._on_table_deed hands it on (its pot's place is the lab's room).
				t.folk.regard.saw_harlan(String(vb), at, t.harlan, null, seated, false, accused)
				if accused != null:
					t.folk.regard.saw_harlan("caught_him" if vb == &"cheat_true" else "accused_him", at, t.harlan, accused, [], true)
				t.folk.news.table(vb, {"men": seated, "accused": accused}, at)
				if vb == &"won_pot":
					# (ValleyFolk._on_table_deed's third call, #1274: the men you took it off, sore a later day.)
					t.folk.manners.broke("won_pot", t.harlan, at, {"table": seated.map(func(m: HumanBody) -> String: return String(m.person_id)), "to_him": true})
		"hole":
			# A ball in the saloon's wall (#1495): the shot as any (`shoot_air`), and the hole's news, held by the
			# men whose stand-in Senses saw him fire (TownNews.hole); the keeper, holding it his, keeps it against
			# him (ShotHoles._charge: the lab has no room to see the hole in later). Seen by nobody: no target.
			shoot(t, HARLAN, &"", false, 1)
			var hole_r: Dictionary = t.folk.news.hole(t.harlan, at + Vector3(0.0, 2.2, 3.0), Vector3.BACK)
			hole_r["keeper"] = "barkeep"
			var held := false
			for pid: StringName in t.folk.news.versions:
				if not t.folk.news.version_of(pid, int(hole_r.id)).is_empty():
					held = true
			if not held:
				rec.unseen = int(rec.get("unseen", 0)) + 1
			var kv: Dictionary = t.folk.news.version_of(&"barkeep", int(hole_r.id))
			if not kv.is_empty() and kv.who == HARLAN and men.has(&"barkeep"):
				t.folk.regard.saw_harlan("holed_wall", at, t.harlan, t._token(&"barkeep"), [], true)
		"night":
			t.folk.news.night(StringName(v), bodies_in(t, area), at)
		"drunk":
			if not _sarge_here(t):
				rec.no_target = int(rec.no_target) + 1
				return
			var vb := String(spec.get("verb", v))
			var d: TownDrunk = t.folk.drunk
			if vb == "jail":
				if not StoryState.has_fact("nolaw.deputy"):
					rec.no_target = int(rec.no_target) + 1
					return
				d.led = true
				d.answer(&"lead", t.harlan)
				d._in_jail(t._token(TownDrunk.ID), t.harlan)
				t._token(TownDrunk.ID)
			elif vb == "let_go":
				d.led = true
				d.answer(&"lead", t.harlan)
				d._let_go(t.harlan)
			else:
				d.answer(StringName(vb), t.harlan)
			_drain(t, said_before)
		"arrest":
			Events.person_arrested.emit(t._token(whom), t.harlan)
		"manners":
			# (#1274) As TownManners' looks hand it on: the row, Harlan the one who did it, the man it's about.
			var row := String(spec.row)
			var info := {}
			match row:
				"earls_chair":
					info = {"owner": "earl"}
				"bar_spot":
					info = {"owner": "rancher" if t.rng.randf() < 0.5 else "miner", "spot": at}
				"stare":
					info = {"owner": String(whom)}
				"chair_knocked":
					for id: StringName in men:
						if t.folk.spot(t.loc[id].get("at", "")).has("chair"):
							info = {"regular": String(id)}
							break
			if row == "kindness":
				t.folk.manners.kindness(t.harlan, "carried_earl")
			elif t.folk.manners.broke(row, t.harlan, at, info).is_empty():
				rec.no_target = int(rec.no_target) + 1  # (nobody who minds it there to see it)
				return
		"law":
			# The jail (#1433 merge 2, TownLaw): a man walked in at the jail's door; let go, the one kept
			# (a townsman's before a shooter's: one dial a verb, `let_go_man`), else none to let go.
			if String(spec.verb) == "jailed":
				t.folk.law.jailed(t._token(whom), t.harlan)
			elif String(spec.verb) == "jailed_drunk":
				# The drunk tank (#1433 merge 3): a man past the line here walked in at the jail's door.
				var drunk: HumanBody = null
				for id: StringName in men:
					if t.folk.law.drunk(t._token(id)):
						drunk = t._token(id)
						break
				if drunk == null:
					rec.no_target = int(rec.no_target) + 1
					return
				t.folk.law.tank(drunk, t.harlan)
			elif String(spec.verb) in ["looked_away", "ignored_crime"]:
				# Look the other way (#1433 merge 4): two townsmen here fight (TownNews.fight) with the deputy by;
				# he watches it out (`look_away`) or walks off from it (`ignored_crime`), and his window runs out.
				var fighters: Array[StringName] = men.duplicate()
				fighters.erase(TownDrunk.ID)
				if fighters.size() < 2 or not StoryState.has_fact("nolaw.deputy"):
					rec.no_target = int(rec.no_target) + 1
					return
				var a: StringName = fighters[t.rng.randi() % fighters.size()]
				fighters.erase(a)
				var b: StringName = fighters[t.rng.randi() % fighters.size()]
				var law: TownLaw = t.folk.law
				Events.deed.emit(t._token(a), &"shove", t._token(b), t._token(b).position)
				if not law.crime(t.folk.news.fight_of(a, b), t.harlan):
					rec.no_target = int(rec.no_target) + 1
					return
				# He stands off from them (not between: that answers it), or walks off past `look_m`.
				var mid: Vector3 = (t._token(a).position + t._token(b).position) * 0.5
				var away: Vector3 = t.harlan.position - mid
				away.y = 0.0
				var off := float(law.d.get("look_m", 15.0)) + 1.0 if String(spec.verb) == "ignored_crime" else 3.0 * float(law.d.get("between_m", 2.0)) + 1.0
				t.harlan.position = mid + (away.normalized() if away.length() > 0.1 else Vector3.FORWARD) * off
				law.look_step(float(law.d.get("look_s", 20.0)) + 0.1)
				t.harlan.position = at
			else:
				var keys: Array = t.folk.law.kept.keys()
				if keys.is_empty():
					rec.no_target = int(rec.no_target) + 1
					return
				keys.sort_custom(func(a: String, b: String) -> bool:
					return t.folk.law.kept[a].why == "man" and t.folk.law.kept[b].why != "man")
				t.folk.law.let_go(String(keys[0]), t.harlan)
	t.folk.news._take_heard()
	area = String(t.you.area)
	for i in range(recs_before, t.folk.news.records.size()):
		t.checks.call(&"allow_seen", t, int(t.folk.news.records[i].id), area)
	_drain(t, said_before)
	rec.done = int(rec.done) + 1
	var after: Dictionary = t.checks.call(&"opinions", t, men)
	var moved: bool = t.checks.call(&"regard_moved", t, v, before, after)
	var news_new: bool = t.folk.news.records.size() > recs_before
	var spoke: bool = _said_n(t) > said_before
	if moved:
		rec.regard = int(rec.regard) + 1
	if news_new:
		rec.news = int(rec.news) + 1
	if spoke:
		rec.spoke = int(rec.get("spoke", 0)) + 1  # (every day's, not only the detail week's)
	if spoke or moved or news_new:
		rec.answered = int(rec.answered) + 1
	t.checks.call(&"verb", t, v, spoke, moved, news_new, men)
	t.event("verb", {"verb": v, "whom": String(whom), "where": area, "spoke": spoke, "regard": moved, "news": news_new})
	var _unused := lines_before


## Harlan walks to the busiest place out of doors or in a public room (a verb wants someone to do it to).
func _go_where_people_are(t: RefCounted) -> void:
	var best := ""
	var best_n := 0
	for a: String in t.harlan_pool:
		var n: int = t.in_area(a, false).size()
		if n > best_n:
			best_n = n
			best = a
	if best != "":
		t.you = (t.areas[best] as Dictionary).duplicate()
		t.you["do"] = "about"
		t.harlan.position = t.you.pos


func _said_n(t: RefCounted) -> int:
	return int(t.folk.heard.size())


## What the game's brains said into ValleyFolk.heard since `from`: said in the lab's ear.
func _drain(t: RefCounted, from: int) -> void:
	var h: Array = t.folk.heard
	var done: int = int(t.today.get("_drained", 0))
	for i in range(maxi(from, done), h.size()):
		var e: Array = h[i]
		t.said(StringName(String(e[0])), String(e[1]), String(e[2]), "answer", HARLAN)
	t.today["_drained"] = h.size()


func _shove_answers(t: RefCounted, whom: StringName) -> void:
	var n := 0
	var name: String = t.folk.news.name_of(whom)
	for id: StringName in t.in_area(String(t.you.area), false):
		if n >= 2:
			break
		var b: CivilianBrain = t.brain_of(id)
		if b != null and t.folk.bark_for(b, "react.shove", {"slots": {"whom": "me" if id == whom else name,
				"Whom": ("me" if id == whom else name).capitalize()}}):
			n += 1


func _sarge_here(t: RefCounted) -> bool:
	return t.day_folk.has(TownDrunk.ID) and t.awake(TownDrunk.ID) and t.loc[TownDrunk.ID].has("at") \
			and String(t.loc[TownDrunk.ID].area) == String(t.you.area)


## A Reaction stage's word (its `brain.bark`, ValleyFolk.bark_for) from the first two calm men who saw it
## within `m` of Harlan: the gun's (react.gun), a shot heard far (react.shot_far).
func _react(t: RefCounted, on: String, m: float, ids: Array = []) -> void:
	var n := 0
	var who: Array = ids if not ids.is_empty() else t.in_area(String(t.you.area), false)
	for id: Variant in who:
		if n >= 2:
			break
		var pid := StringName(String(id))
		if pid == TownDrunk.ID or t.dead.has(pid) or not t.loc.get(pid, {}).has("at"):
			continue  # (a man on the book has no body: no Reaction)
		if ids.is_empty() and (t._token(pid).position as Vector3).distance_to(t.harlan.position) > m:
			continue
		if t.folk.bark_for(t.brain_of(pid), on):
			n += 1


## Sarge sees Harlan come by: his jibe (TownDrunk.jibe, the game's), once a meeting.
func jibe(t: RefCounted) -> void:
	if not _sarge_here(t):
		return
	var d: TownDrunk = t.folk.drunk
	if d.met and _jibed_day == t.day:
		return
	_jibed_day = t.day
	var from := _said_n(t)
	var n0: int = t.folk.news.records.size()
	d.met = false
	if StoryState.has_fact("nolaw.deputy"):
		d.jibe(t._token(TownDrunk.ID), t.harlan)
	for i in range(n0, t.folk.news.records.size()):
		t.checks.call(&"allow_seen", t, int(t.folk.news.records[i].id), String(t.you.area))
	_drain(t, from)


# --- Shots and incidents ---------------------------------------------------------------------------

## `by` fires `n` shots at `whom` (none: in the air), hitting him (dead if `kill`): the noise (TownNews
## makes the record), each man who hears it hands in what he sensed (TownNews.heard, the maker only if
## seen), the deed, the death, and each who sees him down (saw_down). The witnesses are logged for the
## checks (who could have seen it).
func shoot(t: RefCounted, by: StringName, whom: StringName, kill: bool, n: int) -> void:
	var shooter: Node3D = t.node_of(by) if by == HARLAN or t.tokens.has(by) else _outsider(t, by, whom)
	var at: Vector3 = t._token(whom).position if whom != &"" else shooter.position
	if by == HARLAN:
		at = t.you.pos if whom == &"" else at
	shooter.position = at + Vector3(2.0, 0.0, 0.0)
	var heard: Array[StringName] = []
	var saw: Array[StringName] = []
	t.age_news(60.0)  # (an earlier shooting this step is a minute older: its own record)
	for i in n:
		Events.noise.emit(at, 1.0, &"gunshot", shooter)
		for id: StringName in t.day_folk:
			if id == whom or t.dead.has(id) or t.loc.get(id, {}).get("away", true):
				continue
			var dist := (t.loc[id].pos as Vector3).distance_to(at)
			if not t.loc[id].has("at"):
				# On the book (indoors, no body): the game has no Senses for him; he learns nothing of it.
				if i == 0 and dist <= Town.HEAR_ASLEEP_M:
					t._odd("indoors_deaf", "%s, indoors at %s %.0f m off, hears nothing of %s's shots (a man on the book has no Senses)" % [id, t.loc[id].in, dist, by])
				continue
			if dist > (Town.HEAR_SHOT_M if t.awake(id) else Town.HEAR_ASLEEP_M):
				continue
			var b: CivilianBrain = t.brain_of(id)
			var maker: Node = shooter if t.sees(id, by) or (by != HARLAN and t.loc.has(by) and false) else null
			if maker == null and _saw_outsider(t, id, shooter):
				maker = shooter
			t.folk.news.heard(b, at, maker)
			if not heard.has(id):
				heard.append(id)
			if maker != null and not saw.has(id):
				saw.append(id)
	t.folk.news._take_heard()
	if whom != &"":
		var man: HumanBody = t._token(whom)
		Events.deed.emit(shooter, &"kill" if kill else &"hit", man, at)
		if kill:
			t.die(whom, &"shot")
		else:
			man.limp = true
			Events.person_fell.emit(man, true)
		for id: StringName in t.day_folk:
			if id != whom and t.sees(id, whom):
				t.folk.news.saw_down(t.brain_of(id), man)
				if not saw.has(id):
					saw.append(id)
		if not kill:
			man.limp = false
	t.checks.call(&"sensed", t, saw, heard, by, whom)
	var far: Array = heard.filter(func(x: StringName) -> bool: return not saw.has(x))
	_react(t, "react.shot_far", 0.0, far)
	t.event("shots", {"by": String(by), "whom": String(whom), "kill": kill, "n": n, "saw": saw.size(), "heard": heard.size()})


var _outsiders := {}


func _outsider(t: RefCounted, id: StringName, near: StringName) -> Node3D:
	var m: HumanBody = _outsiders.get(id)
	if m == null or not is_instance_valid(m):
		m = Tokens.Body.new()
		m.name = "Outsider_" + String(id)
		m.person_id = id
		m.physiology = Physiology.new()
		t.root.add_child(m)
		_outsiders[id] = m
	if near != &"":
		m.position = t._token(near).position
	return m


func _saw_outsider(t: RefCounted, id: StringName, shooter: Node3D) -> bool:
	if not _outsiders.values().has(shooter):
		return false
	var l: Dictionary = t.loc.get(id, {})
	if l.is_empty() or not t.awake(id):
		return false
	var d := (l.pos as Vector3).distance_to(shooter.position)
	return d < 6.0 or (not l.indoors and d <= (Town.SIGHT_NIGHT_M if t.is_dark() else Town.SIGHT_DAY_M))


func incident(t: RefCounted, what: String) -> void:
	var alive: Array[StringName] = []
	for id: StringName in t.day_folk:
		if not t.dead.has(id) and not t.loc.get(id, {}).get("away", true):
			alive.append(id)
	if alive.is_empty():
		return
	var whom: StringName = alive[t.rng.randi() % alive.size()]
	var recs := int(t.folk.news.records.size())
	var seen_by: Array[StringName] = []
	for id: StringName in t.day_folk:
		if id != whom and t.sees(id, whom):
			seen_by.append(id)
	var who := &""
	match what:
		"shot":
			shoot(t, &"rider", whom, false, 2)
			who = &"rider"
		"killed":
			shoot(t, &"rider", whom, true, 2)
			who = &"rider"
		"died":
			t.die(whom, &"illness")
		"fight":
			var others: Array[StringName] = t.in_area(String(t.loc[whom].area), false)
			others.erase(whom)
			if others.is_empty():
				return
			who = others[t.rng.randi() % others.size()]
			Events.deed.emit(t._token(who), &"shove", t._token(whom), t._token(whom).position)
		"arrest":
			Events.person_arrested.emit(t._token(whom), _outsider(t, &"marshal", whom))
	var got_news: bool = t.folk.news.records.size() > recs
	t.agg.incidents[what] = (t.agg.incidents.get(what, {"n": 0, "news": 0, "seen": 0}) as Dictionary)
	var inc: Dictionary = t.agg.incidents[what]
	inc.n = int(inc.n) + 1
	if got_news:
		inc.news = int(inc.news) + 1
	inc.seen = int(inc.seen) + seen_by.size()
	t.checks.call(&"incident", t, what, whom, who, seen_by, got_news)
	t.event("incident", {"kind": what, "whom": String(whom), "who": String(who), "seen_by": seen_by.size(), "news": got_news})
