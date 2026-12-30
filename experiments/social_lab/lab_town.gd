extends RefCounted
## The social lab's town (#1423): the town's minds run with no scene, from the game's own classes.
##
## The game's code that runs here, unchanged: ValleyFolk (out of the tree: its data, clock, book, state)
## with its FolkDayBook (the hour, the town's day, day kinds, each man's block and round legs, the news'
## turn, the talk sets, bark_ctx, bark_for), FolkRoster (spots), TownBook, TownNews (records, versions,
## telling, the book's telling, overnight, view of Harlan, lines), TownRegard, TownBarks, TownScript,
## Overheard (its tags, its heard-day), TownDrunk (jibes and answers), StoryState and Missions.
##
## The stand-in world (this file) answers what a mind asks of the world: where each man is (his block's
## place: a lot or a building's room from the data, a point by ValleyLayout), who sees whom (the same
## place, or both out of doors within a day's or a night's reach), who hears a shot, who's near enough
## to talk. Men are tokens (lab_tokens.gd: the game's HumanBody, CivilianBrain, Senses and Player with
## their bodies left unbuilt). What a CivilianBrain's tick would do with what he senses is done by the
## same calls the brain makes (TownNews.heard / saw_down, ValleyFolk.bark_for); the pairing of two calm
## men for telling and the choice of an exchange are the lab's (they need bodies at posts), each
## asking the game's own rules (TownNews._piece/_told, TownBarks.holds, Overheard.tags_of).

const Tokens := preload("res://experiments/social_lab/lab_tokens.gd")

## A step of the clock (hours) and the real seconds it is (config/day_cycle.tres: a day 2700 s).
const STEP_H := 0.25
const DAY_S := 2700.0
## Sight by day and by night (the people layout: reach 60 m by a day's light, 14 m by a night sky's).
const SIGHT_DAY_M := 60.0
const SIGHT_NIGHT_M := 14.0
## A shot heard this far by a man awake, this far by a man asleep (it wakes him).
const HEAR_SHOT_M := 300.0
const HEAR_ASLEEP_M := 60.0
## Days kept in full (each man's day, every line) for the chronicle; the rest counted only.
const DETAIL_DAYS := 7
const HARLAN := &"harlan"

var seed_value := 1
var rng := RandomNumberGenerator.new()
var folk: ValleyFolk
var clock: DayCycle
var layout: ValleyLayout
var root: Node3D
var harlan: Player
var tokens := {}
var day_folk: Array[StringName] = []
## id -> where he is now: {area, in, at, do, indoors, away, pos, asleep}.
var loc := {}
var you := {}
var day := 1
var hour := 5.0
var steps := 0
var dead := {}
var areas := {}
var harlan_pool: Array = []
var scen: RefCounted
var checks: RefCounted
## What came out: counters over every day (`agg`), the first days in full (`detail`), this day's (`today`).
var agg := {}
var detail: Array = []
var today := {}
var _ages := {}
var _last_area := {}
var _closed := false
## `--proposed=1` (#1434): the people who have a card but no body yet come too, each from his card's
## `day_blocks` in docs/story/people.json (a day in valley_folk.json's own format), with the card's `dials`
## and `home_in`. They're added to this run's copy of the roster only: config/valley_folk.json is the
## people factory's (#1415). `lab_places`: people.json's `proposed_places`, the places their days name
## that aren't lots yet (the depot, the Railroad Saloon, a house): a room men meet in, `public` if
## Harlan could stand there and hear them.
static var proposed := false
var lab_places := {}


func _init(s: int, parent: Node) -> void:
	seed_value = s
	rng.seed = hash(["social_lab", s])
	StoryState.wipe()
	layout = ValleyLayout.main()
	root = Node3D.new()
	root.name = "SocialLab%d" % s
	parent.add_child(root)
	clock = DayCycle.new()
	clock.day = 1
	clock.time_of_day = 5.0
	folk = ValleyFolk.new()
	folk.data = JSON.parse_string(FileAccess.get_file_as_string("res://config/valley_folk.json"))
	if proposed:
		_add_proposed()
	folk.layout = layout
	folk._clock = clock
	folk.run_seed = s
	folk.book = TownBook.from_data(folk.data.get("book", {}))
	folk.news = TownNews.new(folk)
	folk.news._rng.seed = hash(["news", s])
	folk.regard = TownRegard.new(folk, folk.data.get("regard", {}))
	folk.barks = TownBarks.new(folk.data.get("barks", {}))
	folk.barks.hearers_of = _hearers_of  # who'd hear a man speak: everyone awake in his place (said's hearers)
	folk.law = TownLaw.new(folk, folk.data.get("law", {}))
	folk.happen = TownHappenings.new(folk, folk.data.get("happen", {}))  # (#993: stepped by the tests, not the lab's days)
	folk.overheard = Overheard.new(folk, folk.data.get("overheard", {}))
	folk.manners = TownManners.new(folk, JSON.parse_string(FileAccess.get_file_as_string(ValleyFolk.MANNERS)))  # (#1274)
	folk.badge = TownBadge.new(folk)  # (#2231: what the doctor's heard of him; its walk up to you is the valley's)
	harlan = Tokens.Harlan.make()
	root.add_child(harlan)
	for p: Dictionary in folk.data.people:
		if p.has("day") and not p.has("act"):
			day_folk.append(StringName(p.id))
	for id: StringName in day_folk:
		_token(id)
	folk.drunk = TownDrunk.new(folk, folk.data.get("drunk", {}))
	_index_areas()
	agg = {"encounters": {}, "lines": {}, "heard_twice": 0, "kinds": {}, "acts": {}, "verbs": {}, "incidents": {},
			"opps": {}, "demand": {}, "seats": {}, "deaths": [], "people_days": {}, "checks": {}, "oddities": {}}


## Off the Events bus and out of the tree (another town may follow in the same process).
func close() -> void:
	if _closed:
		return
	_closed = true
	for sig: Signal in [Events.noise, Events.deed, Events.person_died, Events.person_fell, Events.shot_fired,
			Events.near_miss, Events.exploded, Events.shouted, Events.person_arrested]:
		for c: Dictionary in sig.get_connections():
			var o: Object = (c.callable as Callable).get_object()
			if o == folk.news or o == folk.regard or o == folk.drunk or o == folk.law or o == folk.manners or o == folk.happen:
				sig.disconnect(c.callable)
	root.queue_free()
	folk.free()
	clock.free()
	StoryState.wipe()


## The proposed people into this run's roster (never the file): see `proposed`.
func _add_proposed() -> void:
	var d := _people_json()
	lab_places = d.get("proposed_places", {})
	var cards: Dictionary = d.get("people", {})
	var have := {}
	for p: Dictionary in folk.data.people:
		have[String(p.id)] = true
	var pools: Dictionary = (folk.data.barks as Dictionary).get("pools", {})
	for id: String in cards:
		var c: Dictionary = cards[id]
		if have.has(id) or not c.has("day_blocks"):
			continue
		(folk.data.people as Array).append({"id": id, "name": String(c.get("role", id)),
				"seed": 3000 + TownScript.seed_of(id, "proposed") % 1000,
				"dials": c.get("dials", {"nerve": 0.5, "nosy": 0.5, "duty": 0.5}),
				"home": String(c.get("home_in", "back@0")), "day": c.day_blocks})
		if String(c.get("sex", "m")) == "f" and not pools.has(id):
			pools[id] = ["townswoman"]


func _people_json() -> Dictionary:
	var path := ProjectSettings.globalize_path("res://") + "docs/story/people.json"
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


# --- The tokens ----------------------------------------------------------------------------------

func _token(id: StringName) -> HumanBody:
	var man: HumanBody = tokens.get(id)
	if man != null and is_instance_valid(man) and man.is_inside_tree():
		# Back among the folk's people (#1433 merge 5): the roster's `_gone` (a jail, the drunk tank) takes him
		# out, and the game's roster puts a man back when he's in the world again; without it Sarge, once jailed,
		# was never `man()` again and every later answer to him did nothing.
		if folk.people.get(id) != man:
			folk.people[id] = man
		return man
	var p := folk._person(id)
	man = Tokens.Body.new()
	man.name = String(id)
	man.person_id = id
	man.rng_seed = TownScript.seed_of(String(id), "seed") % 100000
	man.physiology = Physiology.new()
	man.has_gun = false
	var brain := Tokens.Brain.new()
	brain.name = "Brain"
	brain.body = man
	for k: String in ValleyFolk.dials_of(p):
		brain.dials[k] = ValleyFolk.dials_of(p)[k]
	var s := Tokens.Sense.new()
	s.name = "Senses"
	s.body = man
	s.town = self
	brain.senses = s
	man.add_child(brain)
	man.add_child(s)
	root.add_child(man)
	if dead.has(id):
		man.physiology.alive = false
	tokens[id] = man
	folk.people[id] = man
	folk.news.join(brain)
	return man


func brain_of(id: StringName) -> CivilianBrain:
	var m: HumanBody = tokens.get(id)
	return m.get_node_or_null(^"Brain") as CivilianBrain if m != null and is_instance_valid(m) else null


func node_of(id: StringName) -> Node3D:
	return harlan if id == HARLAN else tokens.get(id) as Node3D


## Senses' answer for a token (lab_tokens.gd's Sense.sees).
func token_sees(body: HumanBody, who: Node) -> bool:
	var b := HARLAN if who is Player else (who as HumanBody).person_id if who is HumanBody else &""
	return sees(body.person_id, b)


# --- Where everyone is ---------------------------------------------------------------------------

## Every place the data's spots and blocks name, by area (a lot's ground and walk, a building's room
## `hall:`, a building on the book `in:`), each with a point; the ones Harlan may walk to.
func _index_areas() -> void:
	for p: Dictionary in folk.data.people:
		if not p.has("day"):
			continue
		var d: Variant = p.day
		var lists: Array = (d as Dictionary).values() if d is Dictionary else [d]
		for bl: Variant in lists:
			if not bl is Array:
				continue
			for b: Dictionary in bl:
				var legs: Array = b.get("round", [b])
				for l: Dictionary in legs:
					var x := _where_of(l)
					if x.is_empty():
						continue
					areas[x.area] = x
					if not x.indoors or String(x.area).begins_with("hall:") or String(x.area).begins_with("at:"):
						if not harlan_pool.has(x.area) and not x.get("away", false):
							harlan_pool.append(x.area)
	harlan_pool.sort()


## Where a block (or a leg) puts a man: {area, in|at, do, indoors, away, pos}; {} if it's no place.
func _where_of(b: Dictionary) -> Dictionary:
	var doing := String(b.get("do", ""))
	if b.has("in"):
		var place := String(b.in)
		if lab_places.has(place):
			var lp: Dictionary = lab_places[place]
			var at: Array = lp.get("at", [0.0, 0.0])
			return {"area": ("at:" if bool(lp.get("public", false)) else "in:") + place, "in": place, "do": doing,
					"indoors": true, "away": false, "pos": Vector3(float(at[0]), 0.0, float(at[1]))}
		if place.contains("@") or layout.lot(place).is_empty():
			return {"area": "away:" + place, "in": place, "do": doing, "indoors": true, "away": true, "pos": Vector3(0, -500, 0)}
		return {"area": "in:" + place, "in": place, "do": doing, "indoors": true, "away": false, "pos": _lot_mid(place)}
	if not b.has("at"):
		return {}
	var sp := folk.spot(b.at)
	var name := String(b.at) if b.at is String else "inline"
	if sp.has("hall"):
		return {"area": "hall:" + String(sp.hall), "at": name, "do": doing, "indoors": true, "away": false,
				"pos": _lot_mid(String(sp.hall)) + _jitter(name)}
	if sp.has("chair") or sp.has("behind") or sp.has("at_bar"):
		# The set's building (#1230: saloon B's bar room, its `hall`), not its old yard's `lot` (#1427: the
		# card players were put in hall:saloon_annex, away from the bar and the table's verbs).
		var set_d: Dictionary = folk.data.get("set", {})
		var set_lot := String(set_d.get("hall", set_d.get("lot", "saloon")))
		return {"area": "hall:" + set_lot, "at": name, "do": doing, "indoors": true, "away": false,
				"pos": _lot_mid(set_lot) + _jitter(name)}
	if sp.has("lot"):
		var at: Array = sp.get("at", [0.0, -1.0])
		return {"area": "lot:" + String(sp.lot), "at": name, "do": doing, "indoors": false, "away": false,
				"pos": FolkRoster.point_of_lot(layout, null, String(sp.lot), float(at[0]), float(at[1]))}
	return {}


func _lot_mid(lot_id: String) -> Vector3:
	var lot := layout.lot(lot_id)
	var w := float(lot.get("x1", 0.0)) - float(lot.get("x0", 0.0))
	return FolkRoster.point_of_lot(layout, null, lot_id, w * 0.5, float(lot.get("depth", 10.0)) * 0.5)


func _jitter(name: String) -> Vector3:
	var h := TownScript.seed_of(name, "spot")
	return Vector3(float(h % 7) - 3.0, 0.0, float((h / 7) % 7) - 3.0) * 0.5


func is_dark() -> bool:
	return ValleyFolk.in_hours(hour, folk.book.dark)


func awake(id: StringName) -> bool:
	if id == HARLAN:
		return true
	var l: Dictionary = loc.get(id, {})
	return not dead.has(id) and not l.is_empty() and String(l.get("do", "")) != "sleep" and not l.get("away", false)


## Does `a` see `b` now? The same place (a room, a lot, a house), or both out of doors within reach.
func sees(a: StringName, b: StringName) -> bool:
	if a == b or dead.has(a) or dead.has(b) or not awake(a):
		return false
	var la: Dictionary = you if a == HARLAN else loc.get(a, {})
	var lb: Dictionary = you if b == HARLAN else loc.get(b, {})
	if la.is_empty() or lb.is_empty() or la.get("away", false) or lb.get("away", false):
		return false
	if la.area == lb.area:
		return true
	if la.indoors or lb.indoors:
		return false
	return (la.pos as Vector3).distance_to(lb.pos) <= (SIGHT_NIGHT_M if is_dark() else SIGHT_DAY_M)


## Who's in an area now (awake, alive), Harlan included as `harlan` if he's there.
func in_area(area: String, with_you := true) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in day_folk:
		if awake(id) and String(loc[id].area) == area:
			out.append(id)
	if with_you and String(you.get("area", "")) == area:
		out.append(HARLAN)
	return out


## Everyone to his block (the game's block_now, legs by the game's _leg_step), the book kept.
func place_all() -> void:
	if folk.law != null:
		folk.law.sober_step()  # the drunk tank's men out at their sober hour (TownLaw.step's, #1433)
	for id: StringName in day_folk:
		if dead.has(id) or folk.gone_for_good.has(id):
			loc[id] = {"area": "gone", "do": "dead", "indoors": true, "away": true, "pos": Vector3(0, -500, 0)}
			continue
		var p := folk._person(id)
		var b := folk.block_now(p, hour)
		if b.has("leg") and folk.daybook._leg_step(id, p, b):
			b = folk.block_now(p, hour)
		var kept := String(folk.kept_out.get(id, ""))
		if folk.law != null and folk.law.kept.values().any(func(e: Dictionary) -> bool: return e.get("folk", false) and String(e.whom) == String(id)):
			b = {"in": "jail", "do": "sit"}  # in the jail's cell till let go (TownLaw, #1433)
		elif kept != "" and kept == ValleyFolk.block_key(b):
			b = {"in": "jail", "do": "sleep"} if id == TownDrunk.ID and folk.drunk.jailed_until >= 0.0 else {"in": FolkRoster.home_of(p), "do": "home"}
		elif kept != "":
			folk.kept_out.erase(id)
		var w := _where_of(b)
		if w.is_empty():
			w = {"area": "away:none", "do": "none", "indoors": true, "away": true, "pos": Vector3(0, -500, 0)}
			_odd("no place", "%s's block at %.2f names no place the lab knows: %s" % [id, hour, str(b)])
		loc[id] = w
		if w.has("in"):
			folk.book.put(id, StringName(String(w.in)), StringName(doing_of(w)))
			folk.state[id] = &"out"
		else:
			folk.book.take(id)
			folk.state[id] = &"in"
		var man := _token(id)
		man.position = w.pos


func doing_of(w: Dictionary) -> String:
	return String(w.get("do", ""))


# --- The clock -----------------------------------------------------------------------------------

## The clock at (town day `d`, hour `h` 5..29): the game's DayCycle's day and hour of day.
func set_clock(d: int, h: float) -> void:
	day = d
	hour = fposmod(h, 24.0)
	clock.day = d + (1 if h >= 24.0 else 0)
	clock.time_of_day = hour


## The folk's seconds (barks' and legs' clock): real seconds since the start, a day 2700 s.
func ran_at(d: int, h: float) -> float:
	return (float(d - 1) * 24.0 + h - 5.0) * DAY_S / 24.0


## Records and versions made `s` real seconds older (the game's frames don't run in the lab: TownNews
## reads ages by physics frames, as its own load_dict shifts them).
func age_news(s: float) -> void:
	var n := int(round(s * Engine.physics_ticks_per_second))
	for r: Dictionary in folk.news.records:
		r.frame = int(r.frame) - n
		r.last_frame = int(r.last_frame) - n
	for pid: Variant in folk.news.versions:
		for rid: Variant in folk.news.versions[pid]:
			var v: Dictionary = folk.news.versions[pid][rid]
			v.frame = int(v.frame) - n


# --- A day ---------------------------------------------------------------------------------------

func run(days: int, from_day := 1) -> void:
	for d in range(from_day, from_day + days):
		run_day(d)


func run_day(d: int, from_step := 0, to_step := -1) -> void:
	var n := int(24.0 / STEP_H)
	if to_step < 0:
		to_step = n
	if from_step == 0:
		_begin_day(d)
	for i in range(from_step, to_step):
		step_at(d, 5.0 + i * STEP_H)
	if to_step == n:
		_end_day(d)


func _begin_day(d: int) -> void:
	set_clock(d, 5.0)
	folk._ran = ran_at(d, 5.0)
	folk.daybook._news_turn()  # the town's day turned: overnight news (the game's own turn)
	today = {"day": d, "kind": String(folk.day_kind(d)), "events": [], "lines": [], "told": [], "people": {},
			"moved": [], "odd": [], "fail": []}
	_count(agg.kinds, today.kind)
	checks.call(&"day_kind", self, d)
	scen.call(&"plan_day", self, d)


func _end_day(d: int) -> void:
	checks.call(&"end_of_day", self, d)
	if d <= DETAIL_DAYS:
		detail.append(today)
	else:
		today.people = {}
		today.lines = today.lines.slice(0, 0)


func step_at(d: int, h: float) -> void:
	set_clock(d, h)
	folk._ran = ran_at(d, h)
	var t0 := Time.get_ticks_usec()
	place_all()
	scen.call(&"place_you", self, d, h)
	var t1 := _prof("place", t0)
	_timeline()
	_meet()
	t1 = _prof("meet", t1)
	scen.call(&"due", self, d, h)
	t1 = _prof("scenarios", t1)
	_tell()
	folk.news._book_step()
	t1 = _prof("tell", t1)
	_talk_to_you()
	_drunk_step()
	# What a man holds against someone near him, a later day (TownManners.look_later, #1274).
	var heard_n: int = folk.heard.size()
	folk.manners.look_later(harlan if not you.get("away", false) else null)
	for i in range(heard_n, folk.heard.size()):
		var e: Array = folk.heard[i]
		said(StringName(String(e[0])), String(e[1]), String(e[2]), "manners", HARLAN)
	t1 = _prof("talk", t1)
	_exchanges()
	t1 = _prof("exchanges", t1)
	checks.call(&"step", self, d, h)
	t1 = _prof("checks", t1)
	age_news(STEP_H * DAY_S / 24.0)
	_prof("age", t1)
	steps += 1


var prof := {}


func _prof(k: String, since: int) -> int:
	var now := Time.get_ticks_usec()
	prof[k] = int(prof.get(k, 0)) + now - since
	return now


func _timeline() -> void:
	if today.day > DETAIL_DAYS:
		return
	for id: StringName in day_folk + [HARLAN]:
		var w: Dictionary = you if id == HARLAN else loc[id]
		if w.is_empty():
			continue
		var key := "%s|%s" % [w.area, doing_of(w)]
		var mine: Array = today.people.get(String(id), [])
		today.people[String(id)] = mine
		if mine.is_empty() or String(mine[-1].key) != key:
			mine.append({"key": key, "from": hour, "area": w.area, "do": doing_of(w), "with": [], "said": [], "heard": []})
		var with_: Array = mine[-1].with
		if awake(id):
			for o: StringName in in_area(String(w.area)):
				if o != id and not with_.has(String(o)):
					with_.append(String(o))


## Who meets whom (same place, both awake), counted once an hour a pair; the seating at the cards.
func _meet() -> void:
	var by_area := {}
	for id: StringName in day_folk:
		if awake(id) and not loc[id].away:
			var a := String(loc[id].area)
			if not by_area.has(a):
				by_area[a] = []
			by_area[a].append(id)
	var hr := int(floor(hour))
	for a: String in by_area:
		var ids: Array = by_area[a]
		ids.sort()
		for i in ids.size():
			for j in range(i + 1, ids.size()):
				var key := "%s|%s|%s" % [ids[i], ids[j], a]
				var seen_key := "%s@%d:%d" % [key, day, hr]
				if _ages.has(seen_key):
					continue
				_ages[seen_key] = true
				_count(agg.encounters, key)
		var seated: Array = []
		for id: StringName in ids:
			if String(loc[id].get("at", "")).begins_with("card"):
				seated.append(String(id))
		if seated.size() >= 2:
			seated.sort()
			var sk := "%s@%d:%d" % [",".join(seated), day, hr]
			if not _ages.has(sk):
				_ages[sk] = true
				_count(agg.seats, ",".join(seated))
	if _ages.size() > 20000:
		_ages.clear()


## Two calm men in one place pass the biggest piece one lacks (TownNews._piece / _told): one telling
## each a step (TownNews.step's pairing needs bodies within TALK_M: the lab's is the same place).
func _tell() -> void:
	var busy := {}
	var ids: Array[StringName] = []
	for id: StringName in day_folk:
		if awake(id) and not loc[id].indoors and not loc[id].away or awake(id) and (String(loc[id].area).begins_with("hall:") or String(loc[id].area).begins_with("at:")):
			ids.append(id)
	ids.sort_custom(func(x: StringName, y: StringName) -> bool: return TownScript.seed_of(String(x), "t%d" % steps) < TownScript.seed_of(String(y), "t%d" % steps))
	for i in ids.size():
		var a := ids[i]
		if busy.has(a):
			continue
		for j in range(i + 1, ids.size()):
			var b := ids[j]
			if busy.has(b) or String(loc[a].area) != String(loc[b].area):
				continue
			var rid := folk.news._piece(a, b) if folk.news.paced(a) else 0
			var teller := a
			var hearer := b
			if rid == 0 and folk.news.paced(b):
				rid = folk.news._piece(b, a)
				teller = b
				hearer = a
			if rid == 0:
				continue
			if folk.news._told(teller, hearer, rid):
				folk.news.began_telling(teller)  # (TownNews._start_talk's: one item, then a gap)
				busy[a] = true
				busy[b] = true
				today.told.append([hour, String(teller), String(hearer), rid, String(loc[a].area)])
			break


# --- What's said in Harlan's hearing -------------------------------------------------------------

## Who'd hear `pid` speak now (TownBarks.hearers_of, the game's FolkDayBook.hearers_of): everyone awake in
## his place, Harlan too if he's there.
func _hearers_of(pid: String) -> Array:
	var sp := StringName(pid)
	var area := String(you.get("area", "")) if sp == HARLAN else String((loc.get(sp, {}) as Dictionary).get("area", ""))
	var out: Array = []
	for h: StringName in in_area(area):
		if h != sp:
			out.append(String(h))
	return out


## A line said: who said it, its id, to whom, where; heard by everyone awake there (and Harlan).
func said(speaker: StringName, line_id: String, text: String, on: String, to: StringName = &"") -> void:
	var area := String(you.get("area", "")) if speaker == HARLAN else String((loc.get(speaker, {}) as Dictionary).get("area", ""))
	var hearers := in_area(area)
	hearers.erase(speaker)
	var l: Dictionary = agg.lines.get(line_id, {"n": 0, "by": {}, "at": {}, "on": on, "heard_by_you": 0})
	agg.lines[line_id] = l
	l.n = int(l.n) + 1
	l.by[String(speaker)] = int(l.by.get(String(speaker), 0)) + 1
	l.at[area] = int(l.at.get(area, 0)) + 1
	if hearers.has(HARLAN):
		l.heard_by_you = int(l.heard_by_you) + 1
	checks.call(&"line", self, speaker, line_id, text, area, hearers)
	if today.day <= DETAIL_DAYS:
		today.lines.append([snappedf(hour, 0.01), String(speaker), line_id, text, area, String(to), on])
		var mine: Array = today.people.get(String(speaker), [])
		if not mine.is_empty():
			mine[-1].said.append([snappedf(hour, 0.01), line_id, text])
		for h: StringName in hearers:
			var theirs: Array = today.people.get(String(h), [])
			if not theirs.is_empty():
				theirs[-1].heard.append([snappedf(hour, 0.01), String(speaker), line_id])


## As Harlan comes into a place: one man there speaks to him (his news, else his set's line, else a
## `pass` bark: ValleyFolk._talk_step's order), the drunk jibes; staying, two men chat (`chat`).
func _talk_to_you() -> void:
	var a := String(you.get("area", ""))
	if a == "" or you.get("away", false):
		return
	var here := in_area(a, false)
	var came := String(_last_area.get("you", "")) != a
	_last_area["you"] = a
	if came:
		for id: StringName in here:
			_count(agg.demand, "pass|%s|%s" % [id, a])
		here.sort_custom(func(x: StringName, y: StringName) -> bool: return TownScript.seed_of(String(x), "pass%d" % steps) < TownScript.seed_of(String(y), "pass%d" % steps))
		for id: StringName in here:
			if id == TownDrunk.ID:
				continue
			if _speak_to_you(id):
				break
	elif here.size() >= 2:
		var x: StringName = here[rng.randi() % here.size()]
		var y: StringName = here[rng.randi() % here.size()]
		if x != y:
			_count(agg.demand, "chat|%s|%s" % [x, a])
			var l := folk.barks.pick("chat", folk.bark_ctx(x, tokens[x]), day, folk._ran)
			if not l.is_empty():
				said(x, String(l[0]), String(l[1]), "chat", y)
				var r := folk.barks.pick("chat.reply", folk.bark_ctx(y, tokens[y]), day, folk._ran)
				if not r.is_empty():
					said(y, String(r[0]), String(r[1]), "chat.reply", x)


## Sarge's own step (TownDrunk.step: the jail kept till morning, his jibe when he sees Harlan within
## call_m), the lab's Harlan stood by him when they share a place.
func _drunk_step() -> void:
	var d: TownDrunk = folk.drunk
	if d == null or not day_folk.has(TownDrunk.ID) or dead.has(TownDrunk.ID):
		return
	var a := String(you.get("area", ""))
	var from: int = folk.heard.size()
	var n0: int = folk.news.records.size()
	if a != "" and loc.has(TownDrunk.ID) and String(loc[TownDrunk.ID].area) == a and loc[TownDrunk.ID].has("at"):
		harlan.position = _token(TownDrunk.ID).position + Vector3(2.0, 0.0, 0.0)
	d.step(STEP_H * DAY_S / 24.0)
	harlan.position = you.get("pos", harlan.position)
	for i in range(n0, folk.news.records.size()):
		checks.call(&"allow_seen", self, int(folk.news.records[i].id), a)
	for i in range(from, folk.heard.size()):
		var e: Array = folk.heard[i]
		said(StringName(String(e[0])), String(e[1]), String(e[2]), "jibe", HARLAN)


func _speak_to_you(id: StringName) -> bool:
	if not TownNews._calm(brain_of(id)):
		return false
	var rid := folk.news.to_say(id)
	# (FolkDayBook._talk_step's: not if one who'd hear it has today, nor straight after another item.)
	var who := folk.barks.hearers(String(id))
	var told := folk.news.line_of(id, rid, HARLAN) if rid != 0 and folk.news.paced(id) else ""
	if told == "" or not folk.barks.news_fresh(who, rid, told, day):
		rid = 0
	if rid != 0:
		var text := told
		folk.news.said(id, rid)
		folk.news.began_telling(id)
		folk.barks.hear_news(who, rid, text, day)
		if text != "":
			said(id, "news.%s" % String(TownNews.kind_of(folk.news.version_of(id, rid))), text, "news", HARLAN)
			return true
	var p := folk._person(id)
	if p.has("says"):
		var l := folk.line_for(String(p.says))
		if not l.is_empty() and folk.barks.any_heard(who, TownBarks.key_of(String(l[0]), String(l[1])), day):
			l = []
		if not l.is_empty():
			folk.barks.hear(who, TownBarks.key_of(String(l[0]), String(l[1])), day)
			folk._said_n[l[0]] = int(folk._said_n.get(l[0], 0)) + 1
			said(id, String(l[0]), String(l[1]), "talk", HARLAN)
			return true
	var b := folk.barks.pick("pass", folk.bark_ctx(id, tokens[id]), day, folk._ran)
	if not b.is_empty():
		said(id, String(b[0]), String(b[1]), "pass", HARLAN)
		return true
	return false


## The exchanges (Overheard's): whose cast are all free at spots with its place's tag (Overheard.tags_of)
## and whose opener's `if` holds (TownBarks.holds on bark_ctx), not heard today (`heard_day`). Each one
## possible counts as a chance (the line demand); with Harlan there, the first (never heard first, the
## more particular, the day's shuffle: Overheard.fitting's order) is held and heard.
func _exchanges() -> void:
	var all := TownScript.exchanges()
	var ya := String(you.get("area", ""))
	var best: Array = []
	var tags := {}
	var ctx := {}
	for id: StringName in day_folk:
		if awake(id):
			tags[id] = folk.overheard.tags_of(id)
	for eid: String in all:
		var ex: Dictionary = all[eid]
		var c: Dictionary = ex["if"]
		if String(c.get("on", "")) != "heard" or bool(ex.get("story", false)):
			continue
		if c.has("hour") and not TownBarks.in_hours(hour, float(c.hour[0]), float(c.hour[1])):
			continue
		var area := ""
		var ok := true
		for who: String in ex.cast:
			var pid := StringName(who)
			if not tags.has(pid) or not (tags[pid] as Array).has(String(ex.place)):
				ok = false
				break
			if area == "":
				area = String(loc[pid].area)
			elif area != String(loc[pid].area):
				ok = false
				break
		if not ok:
			continue
		var opener := StringName(String(ex.lines[0].who))
		if not ctx.has(opener):
			ctx[opener] = folk.bark_ctx(opener, tokens[opener])
		if not TownBarks.holds(c, ctx[opener]):
			continue
		var hr := int(floor(hour))
		var ok_key := "%s@%d:%d" % [eid, day, hr]
		if not _ages.has(ok_key):
			_ages[ok_key] = true
			_count(agg.opps, "%s|%s|%s" % [",".join(_sorted(ex.cast)), String(ex.place), area])
		if area != ya:
			continue
		var last := int(folk.overheard.heard_day.get(eid, -1))
		if last == day or (String(c.get("once", "")) == "ever" and last >= 0):
			continue
		best.append([0 if last < 0 else 1, last, -(TownBarks.specificity(c) + (ex.cast as Array).size()),
				TownScript.seed_of(eid, "%d:%d" % [day, folk.run_seed]) % 9973, eid])
	if best.is_empty():
		return
	best.sort()
	var eid: String = best[0][4]
	folk.overheard.heard_day[eid] = day
	for l: Dictionary in all[eid].lines:
		var text := TownScript.pick([String(l.id)], TownScript.seed_of(String(l.who), String(l.id)))
		said(StringName(String(l.who)), String(l.id), text, "heard", StringName(String(l.to)))


static func _sorted(a: Array) -> Array:
	var b := a.duplicate()
	b.sort()
	return b


# --- Ties (docs/story/people.json `ties`, #1434: family, friend, enemy, owes, owed, works_for, employs) ---

var _ties := {}


## `a`'s tie to `b`: his card's `ties` entry for b (its `kind`), else b's for him turned round (owes <->
## owed, works_for <-> employs), else what he feels (a `likes` counts as friend, a `dislikes` as enemy:
## one-sided, so only his own), else "stranger".
func tie(a: StringName, b: StringName) -> String:
	if _ties.is_empty():
		_ties["_"] = true
		var ps: Dictionary = _people_json().get("people", {})
		var back := {"owes": "owed", "owed": "owes", "works_for": "employs", "employs": "works_for"}
		for id: String in ps:
			var c: Dictionary = ps[id]
			for e: Variant in c.get("ties", []):
				if e is Dictionary and (e as Dictionary).has("id"):
					var kind := String((e as Dictionary).get("kind", "friend"))
					_ties["%s>%s" % [id, e.id]] = kind
					if not _ties.has("%s>%s" % [e.id, id]):
						_ties["%s>%s" % [e.id, id]] = String(back.get(kind, kind))
		for id: String in ps:
			for k: String in ["likes", "dislikes"]:
				for e: Variant in (ps[id] as Dictionary).get(k, []):
					if e is Dictionary and (e as Dictionary).has("id") and not _ties.has("%s>%s" % [id, e.id]):
						_ties["%s>%s" % [id, e.id]] = "friend" if k == "likes" else "enemy"
	return String(_ties.get("%s>%s" % [a, b], "stranger"))


# --- Helpers -------------------------------------------------------------------------------------

func event(what: String, info := {}) -> void:
	var e := {"h": snappedf(hour, 0.01), "what": what}
	e.merge(info)
	today.events.append(e)


func _odd(kind: String, text: String) -> void:
	_count(agg.oddities, kind)
	if today.has("odd") and (today.odd as Array).size() < 40:
		today.odd.append("%.2f %s" % [hour, text])


static func _count(d: Dictionary, k: Variant, n := 1) -> void:
	d[k] = int(d.get(k, 0)) + n


## Kill or wound a man (the game's Events, as a body's would: TownNews and TownRegard take them).
func die(id: StringName, cause: StringName) -> void:
	if dead.has(id):
		return
	dead[id] = {"day": day, "hour": hour, "cause": String(cause)}
	var man := _token(id)
	man.physiology.alive = false
	folk.state[id] = &"dead"
	folk.book.take(id)
	loc[id] = {"area": "gone", "do": "dead", "indoors": true, "away": true, "pos": Vector3(0, -500, 0)}
	Events.person_died.emit(man, cause)
	agg.deaths.append([day, snappedf(hour, 0.01), String(id), String(cause)])
