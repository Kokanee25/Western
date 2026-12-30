class_name TownStrangers
extends RefCounted
## Strangers in town (#2279; docs/briefs/strangers-in-town.md): one weekday evening two or three rough men ride in, drink
## at the saloon's bar, and lean on people a step at a time: a shove, a beating, the till at gunpoint, the guns out (past
## the shove it's StrangersGuns', #2286); then they go. The day is drawn
## from the town's `run_seed` (`day_of`), at most one a week. The numbers and the men's cards: config/strangers.json; the
## lines: docs/scripts/town.json, scene `strangers`.
## - **What they are**: OutlawBrains (their nerve, their crew, giving up), not rows of the town's folk. No day, no name anybody knows ("one of them that rode in"); but a man all the same: shot, he's news and the badge's business
##   (TownNews, TownBadge). They warn a man off and never draw of themselves (`Relations.most`); shot at, they fight.
## - **How they run**: one happening of kind `strangers` in TownHappenings.running (`h`), so T (the quick word), standing
##   between, a shake of the head and a drawn gun reach it as they do a quarrel. G sends them out, or up close takes one
##   who's leaned on somebody. Stopped, their leader makes up his mind (TownTrouble.answer_of): they go, or he laughs.
## - **Nobody rides yet**: no man in the game sits a horse but you. Their horses are put at the saloon while you're
##   looking elsewhere and they walk in from them; they go the same way.
## - **One of them jailed**, his friends come back for him that night (StrangersNight, `night`, #2292): `visit` and `h` are
##   theirs then, marked `night`, and what's done to them there goes to it.
## - **Slept through** (or a clock jumped), the visit has still been, with nobody to stop it, and the town tells it. A save
##   is made only when you wake, so none is ever saved half done.

const DATA := "res://config/strangers.json"
const PREFIX := "stranger_"

var hp: TownHappenings
var folk: ValleyFolk
var d: Dictionary
## This week's: {day, h, men: [ids], phase (planned, in, going), done (leans run to their end), by (whose), stops, words (by the deputy),
## taken: [ids], jailed: [ids], guns, took: [{by, from, cents, what, back}], tab: {by, to, cents} the bottle's, shots (over the room's heads),
## by_harlan (it came to a fight, and with him)}. {} when none's drawn or it's over.
var visit := {}
## Town weeks whose evening is settled (had, or missed): week -> how it ended.
var had := {}
## Past the shove (#2286).
var rough: StrangersGuns
## The night after one's jailed (#2292).
var night: StrangersNight
## Those in the world: id -> HumanBody.
var men := {}
var horses := {}
## The happening while they're in the room, {} else.
var h := {}
var _look := 0.0
## [town day, night hour] at the last look: what a clock jump jumped from.
var _was := []
var _tries := {}
var _gone_t := {}
var _left_t := {}
## A man's moved from where he stood (m).
const STOOD_M := 0.3
static var _seen_as := {}


func _init(owner: TownHappenings, data: Dictionary = {}) -> void:
	hp = owner
	folk = owner.folk
	d = data if not data.is_empty() else load_data()
	rough = StrangersGuns.new(self)
	night = StrangersNight.new(self)


static func load_data() -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return v if v is Dictionary else {}


static func is_one(id: StringName) -> bool:
	return String(id).begins_with(PREFIX)


## What he's called on the screen: by the look of him, not the name on his card.
static func seen_as(id: StringName) -> String:
	if _seen_as.is_empty():
		_seen_as = (load_data() as Dictionary).get("men", {})
	return String((_seen_as.get(String(id), {}) as Dictionary).get("seen_as", "A stranger"))


static func _n(from: Dictionary, k: String, dflt: float) -> float:
	return float(from.get(k, dflt))


func _v() -> Dictionary:
	return d.get("visit", {})


func card(id: StringName) -> Dictionary:
	return (d.get("men", {}) as Dictionary).get(String(id), {})


func man(id: StringName) -> HumanBody:
	var m: Variant = men.get(id, rough.bodies.get(id) if not folk.gone_for_good.has(id) else null)
	if m == null and is_one(id) and folk.law != null:
		m = folk.law._cells.get(night.key_of(id), night.loose.get(id))  # (in the jail, or let out of it)
	return m as HumanBody if m != null and is_instance_valid(m) else null


# --- The day ------------------------------------------------------------------------------------------

static func week_of(day: int) -> int:
	return floori((day - 1) / 7.0)


## This run's visit in `week`: {day, h, men}, or {} (a week nobody comes). The same for the same run, whenever asked.
static func draw(run_seed: int, week: int, dd: Dictionary) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([run_seed, week, "strangers"])
	var n: Dictionary = dd.get("day", {})
	var comes := r.randf() < _n(n, "odds", 0.85)
	var days: Array = []
	for day in range(week * 7 + 1, week * 7 + 8):
		if (n.get("days", []) as Array).any(func(x: Variant) -> bool: return int(x) == Calendar.weekday(day)) and not Calendar.is_payday(day):
			days.append(day)
	if days.is_empty():
		return {}
	var on: int = days[r.randi() % days.size()]
	var at := r.randf_range(_n(n, "from", 18.9), _n(n, "to", 19.9))
	var by := {}
	var ids: Array = (dd.get("men", {}) as Dictionary).keys()
	ids.sort()
	for id: String in ids:
		if id.begins_with(PREFIX):
			by.get_or_add(String(dd.men[id].role), []).append(id)
	var who: Array = []
	for role: String in ["leader", "hothead", "green"]:
		var some: Array = by.get(role, [])
		if some.is_empty():
			continue
		var pick: String = some[r.randi() % some.size()]
		if role != "green" or r.randf() < _n(n, "three", 0.6):
			who.append(pick)
	if not comes or on < int(n.get("first", 3)):
		return {}
	return {"day": on, "h": at, "men": who}


## Today's, if today's the day and it hasn't been.
func plan(day: int) -> void:
	if not visit.is_empty() or had.has(week_of(day)):
		return
	var x := rough.living(draw(folk.run_seed, week_of(day), d))
	if x.is_empty() or int(x.day) != day:
		return
	visit = _fresh(x)
	hp.log.append(["strangers_planned", day, snappedf(float(x.h), 0.01), x.men])


func _fresh(x: Dictionary) -> Dictionary:
	return {"day": int(x.day), "h": float(x.h), "men": (x.men as Array).duplicate(), "phase": "planned", "done": [], "by": [], "stops": 0,
			"words": 0, "stood": 0, "taken": [], "saw": [], "jailed": [], "guns": 0, "took": []}


## Tonight, now (the bridge's and the tests'): whoever `ids` names, else the week's own draw of men.
func come(ids: Array = []) -> bool:
	if not visit.is_empty():
		return false
	var x := draw(folk.run_seed, week_of(folk.town_day()), d)
	if ids.is_empty():
		ids = x.get("men", ["stranger_harve", "stranger_lon", "stranger_newt"])
	visit = _fresh({"day": folk.town_day(), "h": hp.night_hour(), "men": ids})
	return true


# --- Each step ----------------------------------------------------------------------------------------

func step(delta: float, harlan: Node3D) -> void:
	if not h.is_empty():
		if night.on():
			night.step(delta, harlan)
		else:
			_room_step(delta, harlan)
	if not rough.goes.is_empty():
		rough.goes_step(delta)
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	if folk._clock != null:
		_was = [folk.town_day(), hp.night_hour()]
	if folk.law != null and not folk.law.kept.is_empty():
		_back_in_cell(harlan)
	night.look(harlan)
	if visit.is_empty():
		return
	match String(visit.phase):
		"planned":
			_due()
		"going":
			_going_step(0.5)


## After a load, one still held has his bunk again till his time's up (TownLaw keeps the book; the body's not saved).
func _back_in_cell(harlan: Node3D) -> void:
	for k: String in folk.law.kept:
		var id := StringName(String(folk.law.kept[k].whom))
		if not is_one(id) or folk.law._cells.has(k) or men.has(id):
			continue
		var cell := folk.law.cell_spot(int(folk.law.kept[k].get("slot", 0)))
		if cell.is_empty() or folk.daybook.seen_man_at(cell[0]):
			continue
		_put_man(id, cell[0], cell[1], false)
		var m := man(id)
		var b := _brain(id)
		men.erase(id)
		b._set_mood(OutlawBrain.Mood.SURRENDERED)
		b.arrested_by = harlan
		b.follow = false
		m.set_pose(&"stand")
		m.set_meta(&"kept", true)
		folk.law._cells[k] = m
		hp.log.append(["strangers_cell", String(id)])


func _due() -> void:
	var now := hp.night_hour()
	if folk.town_day() == int(visit.day) and now < float(visit.h):
		return
	if folk.town_day() != int(visit.day) or now > _n(d.get("day", {}), "until", 21.5):
		_settle("missed")  # (a story act, a scene, or your eyes on the rail all evening: they never came)
		return
	if not hp._free_to_start() or (folk.room != null and folk.room.since_trouble < hp._n("quiet_s", 20.0)):
		return
	_ride_in()


## The visit's over: how, for the week's book; nobody left to run.
func _settle(how: String) -> void:
	if not night.on():
		had[week_of(int(visit.day))] = how
	hp.log.append(["strangers_over", how, (visit.done as Array).duplicate(), int(visit.stops)])
	hp.running.erase(h)
	night.owe(visit)
	h = {}
	visit = {}
	_tries.clear()
	_gone_t.clear()
	_left_t.clear()


# --- In ------------------------------------------------------------------------------------------------

func _places() -> Dictionary:
	return d.get("places", {})


## Horse `i`'s [transform, where a man stands by it, the rein's end]: nose to the saloon's walk.
func _horse_spot(i: int) -> Array:
	var pl := _places()
	var ab: Array = (pl.get("horses", []) as Array)[i]
	var at := folk.roster.lot_point(String(pl.lot), float(ab[0]), float(ab[1]))
	var front := folk.roster.lot_point(String(pl.lot), float(ab[0]), 0.0)
	var to := front - at
	to.y = 0.0
	to = to.normalized()
	# (His head is at -X in his own space: Horse.)
	var x := -to
	var b := Basis(x, Vector3.UP, x.cross(Vector3.UP))
	return [Transform3D(b, at), at + b.z * _n(pl, "stand_off_m", 1.1), at + to * 1.7]


## Their horses at the saloon and the men beside them, once nobody'd see it done. False: not now.
func _ride_in() -> bool:
	if folk.places == null or folk.roster.hall_point(String(_places().hall), (_places().bar as Array)[0]) == Vector3.INF:
		return false
	var spots: Array = []
	for i in (visit.men as Array).size():
		var s := _horse_spot(i)
		if folk.daybook.seen_man_at(s[1]) or folk.daybook.seen_man_at((s[0] as Transform3D).origin):
			return false
		spots.append(s)
	for i in spots.size():
		var id := StringName(String(visit.men[i]))
		_put_horse(id, spots[i])
		_put_man(id, spots[i][1], (spots[i][0] as Transform3D).origin)
		rough.arrives(id)
	visit.phase = "in"
	h = {"kind": "strangers", "phase": "drink", "t": 0.0, "a": lead(), "b": lead(), "w": &"", "heat": 0.0, "stayed": false, "escalated": "",
			"words": 0, "gesture": HeadGesture.new(), "at": man(lead()).global_position, "lean": "", "next": 0, "say_t": 0.0, "turn": 0}
	hp.running.append(h)
	for i in (visit.men as Array).size():
		_to_bar(StringName(String(visit.men[i])), i)
	hp.log.append(["strangers_in", visit.men])
	# Whoever's out there to see them come tells it.
	visit["rid"] = _news(&"strangers_in", lead(), &"", _count_words(), [], false)
	return true


func _put_horse(id: StringName, spot: Array) -> void:
	if not Horse.available():
		return
	var horse := Horse.new()
	horse.set_meta(&"not_to_ride", true)
	horse.name = "Horse_" + String(id)
	folk.get_parent().add_child(horse)
	horse.global_transform = spot[0]
	horse.tie_to((spot[2] as Vector3) + Vector3.UP * 0.9)
	horses[id] = horse
	# (Asleep out of sight with the street's own: ValleyStreetDressing wakes and rests them.)
	var dress: Variant = folk.get_parent().get("street_dress")
	if dress is ValleyStreetDressing:
		(dress as ValleyStreetDressing).horses.append(horse)


## His body by his card, not in the world yet (BodyStages remakes a dead one's from it).
func make_body(id: StringName) -> HumanBody:
	var c := card(id)
	var m := HumanBody.new()
	m.name = String(c.get("name", id))
	m.person_id = id
	m.rng_seed = int(c.get("seed", 600))
	m.body_model = StringName(String(c.get("model", "outlaw")))
	m.shirt_color = FolkRoster._colour(c.get("shirt", [0.5, 0.45, 0.4]))
	m.coat_color = FolkRoster._colour(c.get("coat", [0, 0, 0, 0]))
	m.hat_color = FolkRoster._colour(c.get("hat", [0.2, 0.17, 0.13]))
	return m


func _put_man(id: StringName, at: Vector3, faces: Vector3, gun := true) -> void:
	var c := card(id)
	var m := make_body(id)
	m.has_gun = gun
	var b := OutlawBrain.new()
	b.name = "Brain"
	b.temper = _n(c.get("dials", {}), "temper", 0.5)
	b.nerve = _n(c.get("dials", {}), "nerve", 0.6)
	b.leads = String(c.get("role", "")) == "leader"
	var mates: Array[StringName] = []
	for o: String in visit.get("men", []):
		if o != String(id):
			mates.append(StringName(o))
	b.friends = mates
	b.places = folk.places
	b.way_out = &"saloonb_corner_out"
	m.add_child(b)
	m.move_child(b, 0)
	m.enter(folk.get_parent(), at, HumanBody.yaw_toward(at, faces))
	b.relations.most = Relations.Stance.WARNING
	men[id] = m


func _brain(id: StringName) -> OutlawBrain:
	var m := man(id)
	return m.get_node_or_null(^"Brain") as OutlawBrain if m != null else null


func _role(id: StringName) -> String:
	return String(card(id).get("role", ""))


## Still his own man in the room: on his feet, calm, not taken.
func present(id: StringName) -> bool:
	var m := man(id)
	var b := _brain(id)
	return m != null and b != null and m.physiology.is_conscious() and not m.limp and b.mood == OutlawBrain.Mood.CALM \
			and not (visit.get("taken", []) as Array).has(String(id))


## Every one of them still in the world with a mind of his own.
func here_or_not() -> Array:
	return men.keys().filter(func(id: StringName) -> bool: return _brain(id) != null)


func here() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in men:
		if present(id):
			out.append(id)
	return out


## Who speaks for them: the leader, else the hothead, else whoever's left.
func lead() -> StringName:
	var some := here()
	for role: String in ["leader", "hothead", "green"]:
		for id: StringName in some:
			if _role(id) == role:
				return id
	return StringName(String(visit.men[0]))


func _send(id: StringName, at: Vector3, face: Vector3, near := 0.8) -> void:
	var b := _brain(id)
	if b == null:
		return
	b.agenda = [{"do": &"to", "at": at, "face": face, "near": near}]
	b._step_started = false


func _to_bar(id: StringName, i: int) -> void:
	var pl := _places()
	var at := folk.roster.hall_point(String(pl.hall), (pl.bar as Array)[i])
	var f: Array = pl.bar_faces
	var face := folk.roster.hall_point(String(pl.hall), [float(f[0]), 0.95, float((pl.bar as Array)[i][2])], 1.4)
	_send(id, at, face)


# --- In the room --------------------------------------------------------------------------------------

func _room_step(delta: float, harlan: Node3D) -> void:
	h.t = float(h.t) + delta
	if men.keys().any(func(id: StringName) -> bool: return _brain(id) != null and _brain(id).mood in [OutlawBrain.Mood.FIGHTING,
			OutlawBrain.Mood.RELOADING, OutlawBrain.Mood.FLEEING, OutlawBrain.Mood.TENDING]):
		if h.lean != "":
			_drop_lean()
		if h.phase != "fight":
			hp.log.append(["strangers_fight"])
		h.phase = "fight"
		h.t = 0.0
		var at_it := here_or_not().filter(func(id: StringName) -> bool: return _brain(id).mood in [OutlawBrain.Mood.FIGHTING, OutlawBrain.Mood.RELOADING] and _in_room(man(id).global_position))
		if not at_it.is_empty():
			rough.hush(man(at_it[0]))
		if harlan != null and here_or_not().any(func(id: StringName) -> bool: return _brain(id).target == harlan):
			visit["by_harlan"] = true
		return
	if rough.at_fists():
		if h.lean != "":
			_drop_lean()
		h.phase = "fists"  # (yours on one of them: whatever they were at waits on how it comes out)
		h.t = 0.0
		return
	var some := here()
	if some.is_empty():
		_go("broken")
		return
	match String(h.phase):
		"fight":
			_go("fight")  # (it's come to shooting and it's over: they've had enough of this town)
		"fists":
			if rough.beat_you(harlan):
				visit["fought"] = true
				h.phase = "gap"  # (you had the worst of it: they carry on)
			else:
				stopped(harlan, true)
		"drink", "gap":
			h.a = lead()
			h.b = h.a
			h.at = man(h.a).global_position
			_say_in_turn(delta, func() -> void: _say(some[int(h.turn) % some.size()], "strangers.drink"), 2.0)
			var by := hp.trouble._harlan_answers(h, some.map(func(id: StringName) -> HumanBody: return man(id)), {"gun_m": _n(d.answers, "gun_m", 10.0),
					"between_m": 0.0, "shake_m": 0.0, "nod_heat": 0.0}, delta, harlan, h.at, h.at) if h.phase == "gap" else ""
			if by == "cowed":
				stopped(harlan, true)
				return
			var wait := _n(_v(), "drink_s", 45.0) if h.phase == "drink" else (_n(_v(), "short_gap_s", 5.0) if h.get("stirred", false) else _n(_v(), "gap_s", 18.0))
			if (h.phase == "gap" or _at_the_bar()) and float(h.t) >= wait:
				_next_lean()
		"lean":
			_lean_step(delta, harlan)


## The drinks' clock starts once the first of them is at the bar.
func _at_the_bar() -> bool:
	if h.has("at_bar"):
		return true
	var pl := _places()
	var bar := folk.roster.hall_point(String(pl.hall), (pl.bar as Array)[0])
	if man(h.a).global_position.distance_to(bar) < 1.5 or float(h.t) > 90.0:
		h["at_bar"] = true
		h.t = 0.0
		# (And everyone in the room has seen three men he doesn't know walk in.)
		for m: HumanBody in _in_there():
			if folk.news != null:
				folk.news.happen_to(m.person_id, int(visit.get("rid", 0)), lead())
		_dated(folk.news.record(int(visit.get("rid", 0))))
		return true
	return false


func _say_in_turn(delta: float, f: Callable, slow := 1.0) -> void:
	h.say_t = float(h.say_t) + delta
	if float(h.say_t) >= _n(_v(), "say_s", 6.0) * slow:
		h.say_t = 0.0
		f.call()
		h.turn = int(h.turn) + 1


func _say(id: StringName, line: String, other := &"", must := false, at: Node = null, extra := {}) -> String:
	if TownScript.words(line).is_empty():
		return ""
	return hp._say(id, line, other, extra, must, at)


## The next worse thing, by whoever's still there to do it, to whoever's there to have it done to; none left, they go.
func _next_lean() -> void:
	var leans: Dictionary = d.leans
	var order: Array = leans.order
	while int(h.next) < order.size():
		var ways := rough.choices(order[int(h.next)])
		h.next = int(h.next) + 1
		for what: String in ways:
			var off := _offender(leans[what])
			var on := _victim(String((leans[what] as Dictionary).to))
			if off == &"" or on == &"":
				hp.log.append(["strangers_skip", what, String(off), String(on)])
				continue
			_begin(what, off, on)
			return
	_go("ran")


func _offender(l: Dictionary) -> StringName:
	for role: String in l.by:
		for id: StringName in here():
			if _role(id) == role:
				return id
	return &""


## Who there is to lean on, `to`: the barkeep at his bar; a woman of the room; a man drinking there, the
## nearest (`meek`: the one with least nerve; `purse`: with most on him); `room`: whoever's awake in it.
func _victim(to: String) -> StringName:
	var near := man(lead()).global_position
	var best: StringName = &""
	var best_d := INF
	for pid: StringName in folk.people:
		var m := folk.folk_man(pid)
		if m == null or m.global_position.y - near.y > 1.5 or not _in_room(m.global_position):
			continue
		var doing := hp.doing(pid)
		var woman := hp.trouble.is_woman(pid)
		var fits := false
		match to:
			"barkeep":
				fits = doing == "counter" and hp.may_cast(pid)
			"woman":
				fits = woman and hp.may_cast(pid)
			"room":
				fits = m.physiology.is_conscious()
			_:
				fits = not woman and doing in ["drink", "lean", "stand", "talk"] and hp.is_free(pid) and not m.limp
		var far := m.global_position.distance_to(near)
		if to == "purse":
			if hp.money.has(pid) <= 0:
				continue
			far -= hp.money.has(pid)
		if to in ["drinker", "meek", "purse"] and not fits and (visit.get("moved", []) as Array).has(String(pid)) and m.physiology.is_conscious():
			fits = not woman  # (nobody else to pick on: him they've had off the bar)
			far += 100.0
		if to == "meek":
			far += 50.0 * hp.trouble.nerve_of(pid)  # (they don't try it on a man who'd give it back)
		if fits and far < best_d:
			best = pid
			best_d = far
	return best


func _in_room(at: Vector3) -> bool:
	return folk.room != null and folk.room.inside(at, 0.5)


func _begin(what: String, off: StringName, on: StringName) -> void:
	h.merge({"phase": "lean", "lean": what, "a": off, "b": off, "w": on, "t": 0.0, "heat": 0.0, "stayed": false, "escalated": "", "words": 0,
			"say_t": 0.0, "turn": 0, "up": false, "asked": false}, true)
	h.erase("stood_in")
	h.erase("stood")
	for k: String in ["hits", "take", "swing_t", "closing", "shot_t"]:
		h.erase(k)
	h.at = folk.folk_man(on).global_position
	if what == "unpaid":
		visit["tab"] = {"by": String(off), "to": String(on), "cents": int(_n(_v(), "bottle_c", 150.0))}
	elif what == "till":
		_to_bar(off, 0)
	elif what != "guns":
		folk.state[on] = &"called"  # (held where he is; the barkeep has his bar, and the room its own minds)
		_close_in()
	hp.log.append(["strangers_lean", what, String(off), String(on)])


## Up to the man he's leaning on, on the side he's coming from.
func _close_in() -> void:
	var m := man(h.a)
	var on := folk.folk_man(h.w)
	if m == null or on == null:
		return
	var dir := m.global_position - on.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.BACK
	_send(h.a, on.global_position + dir * _n(_v(), "close_m", 0.85), on.global_position + Vector3.UP * 1.5, 0.6)


## How long this one goes on before it's done (s).
func lean_s(what := String(h.lean)) -> float:
	return _n(_v(), "lean_s", 50.0) * _n(d.leans[what], "share", 1.0)


func _lean_step(delta: float, harlan: Node3D) -> void:
	var ma := man(h.a)
	var mw := folk.folk_man(h.w)
	if ma == null or mw == null or not present(h.a) or not mw.physiology.is_conscious():
		if rough.beaten():
			_lean_done(harlan)
			return
		if h.lean == "guns" and present(h.a) and _victim("room") != &"":
			h.w = _victim("room")
			return
		_drop_lean()
		h.phase = "gap"
		h.t = 0.0
		return
	h.at = mw.global_position if h.lean != "guns" else ma.global_position
	var what := String(h.lean)
	if not bool(h.up):
		# On his way over. (He starts on him from where he's got to, if there's no nearer.)
		if not what in ["unpaid", "till", "guns"] and ma.global_position.distance_to(mw.global_position) > _n(_v(), "close_m", 0.85) + 0.7 and float(h.t) < _n(_v(), "walk_s", 16.0):
			return
		h.up = true
		h.t = 0.0
		if what != "guns":
			mw.face(ma.global_position + Vector3.UP * 1.5)
		rough.begin(what, h.a, mw)
		_say(h.a, "strangers.%s.0" % what, h.w, true, mw)
	var by := _answered(delta, ma, mw, harlan)
	if by != "":
		stopped(harlan, by == "cowed")
		return
	h.heat = clampf(float(h.t) / lean_s(), 0.0, 1.0)
	if rough.step(delta, ma, mw):
		return
	if not bool(h.asked) and float(h.t) >= _n(_v(), "ask_s", 14.0) and hp.trouble._deputy_by(harlan, mw.global_position, _n(_v(), "ask_m", 12.0)) \
			and _say(h.w, "strangers.%s.ask" % what, h.a, false, harlan) != "":
		h.asked = true
		hp.log.append(["asked", "strangers", String(h.w)])
		hp.trouble.tell_keys(h, harlan)
	if float(h.t) >= lean_s():
		_lean_done(harlan)
		return
	_say_in_turn(delta, func() -> void:
		var late := 1 if float(h.heat) < 0.6 else 2
		if int(h.turn) % 2 == 0:
			_say(h.w, "strangers.%s.them.%d" % [what, late - 1], h.a, false, ma)
		else:
			_say(h.a, "strangers.%s.%d" % [what, late], h.w, false, mw))


## What the deputy's body says to it (TownTrouble._harlan_answers). A stand between them is a step of his own just now, not
## the two of them edging round a man who hasn't stirred (played: stood at the bar watching, he'd "stopped" them).
func _answered(delta: float, ma: HumanBody, mw: HumanBody, harlan: Node3D) -> String:
	_still_between(ma, mw, harlan)
	if harlan != null:
		var was: Vector3 = h.get("me", harlan.global_position)
		# (On his own feet, or set there; not knocked a hand's breadth by the man being beaten beside him.)
		var went := was.distance_to(harlan.global_position)
		var walked := went > 0.005 and (not harlan is Player or (harlan as Player).is_walking() or went > 0.3)
		h["still_s"] = 0.0 if walked else float(h.get("still_s", 9.0)) + delta
		h["me"] = harlan.global_position
	var by := hp.trouble._harlan_answers(h, [ma], d.answers, delta, harlan, mw.global_position, ma.global_position)
	if by == "between" and float(h.still_s) > 0.6:
		h["stood_in"] = true
		return ""
	return by


## Stepping between them is his doing: when it's they who've moved (the barkeep down his bar) and he's stood where he
## was, where he stands is judged afresh (TownHappenings.stepped_in).
func _still_between(ma: HumanBody, mw: HumanBody, harlan: Node3D) -> void:
	if harlan == null:
		return
	var now := [ma.global_position, mw.global_position, harlan.global_position]
	var was: Array = h.get("stood", [])
	if was.is_empty() or (now[2] as Vector3).distance_to(was[2]) > STOOD_M:
		h["stood"] = now
	elif (now[0] as Vector3).distance_to(was[0]) > STOOD_M or (now[1] as Vector3).distance_to(was[1]) > STOOD_M:
		h.erase("stood_in")
		h["stood"] = now


## Nobody stopped it: it goes its way, and those who saw it have it to tell.
func _lean_done(harlan: Node3D) -> void:
	var what := String(h.lean)
	var ma := man(h.a)
	var mw := folk.folk_man(h.w)
	(visit.done as Array).append(what)
	(visit.by as Array).append(String(h.a))
	hp.log.append(["strangers_did", what, String(h.a), String(h.w)])
	match what:
		"unpaid":
			_say(h.a, "strangers.unpaid.done", h.w, true, mw)
			_news(&"strangers_unpaid", h.a, h.w, "", [mw], false)
		"place":
			_say(h.w, "strangers.place.done", h.a, true, ma)
			var was := mw.global_position
			_move_off(mw, ma)
			_send(h.a, was, ma.global_position + (was - ma.global_position).normalized() * 3.0 + Vector3.UP * 1.4)
			_news(&"strangers_place", h.a, h.w, "", [mw], false)
		"pester":
			_say(h.w, "strangers.pester.done", h.a, true, ma)
			_move_off(mw, ma)
			_news(&"pester", h.a, h.w, "a woman at the bar", [mw], false)
		"shove":
			_say(h.a, "strangers.shove.done", h.w, true, mw)
			hp._shove(ma, mw)
		"beat":
			_say(h.a, "strangers.beat.done", h.w, true, mw)
			_news(&"strangers_beat", h.a, h.w, "", [mw], false)
			var who := StringName(h.w)
			hp._later.append([hp.trouble._n(hp.trouble._fd(), "after_s", 25.0), func() -> void: hp.trouble._to_doctor(who)])
		"till", "holdup":
			var n := rough.rob(h.a, h.w, what)
			_say(h.a, "strangers.%s.done" % what if n > 0 else "strangers.gun.nothing", h.w, true, mw)
			if n > 0:
				_news(&"strangers_till" if what == "till" else &"strangers_purse", h.a, h.w, TownMoney.words(n), [mw], false)
		"guns":
			_news(&"strangers_guns", h.a, &"", _count_words(), [], false)
	if hp.trouble._stood_by(h, mw):
		visit.stood = int(visit.stood) + 1
	_drop_lean()
	if what == "guns":
		_go("ran")  # (there's nothing worse, and nobody stays to finish his drink)
		return
	h.phase = "gap"
	h.t = 0.0
	h["stirred"] = false


## `on` gives him the room he wants.
func _move_off(on: HumanBody, from: HumanBody) -> void:
	var away := on.global_position - from.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.FORWARD
	var to := hp.trouble._off_to(on, away, _n(_v(), "off_m", 2.6))
	var b := on.get_node_or_null(^"Brain") as CivilianBrain
	if to != Vector3.INF and b != null:
		b.go_to(to, from.global_position)
		(visit.get_or_add("moved", []) as Array).append(String(on.person_id))


## Off the one he was leaning on. One he's moved off keeps clear till they're gone; the rest have their evening back.
func _drop_lean() -> void:
	if rough.gunned():
		# (A gun was on him, whatever came of it: those who saw it know it, and it's cause enough for the deputy's, TownNews.had_cause.)
		if h.lean != "guns" and not (visit.done as Array).has(h.lean):
			_news(&"strangers_gun_on", h.a, h.w, "", [folk.folk_man(h.w)], false)
		rough.put_up()
	if h.w != &"" and not (visit.get("moved", []) as Array).has(String(h.w)):
		hp.trouble._release([h.w])
	h.lean = ""
	h.w = &""


# --- What the deputy does --------------------------------------------------------------------------------

## He's stopped it: the leader makes up his mind, they go or he laughs it off (and sooner starts again, if it's only
## stirred them).
func stopped(harlan: Node3D, threat := false) -> void:
	if night.on():
		night.stopped(harlan, threat)
		return
	visit.stops = int(visit.stops) + 1
	if threat:
		visit.guns = int(visit.guns) + 1
	hp.log.append(["strangers_stopped", String(h.lean), threat])
	var id := lead()
	var ans := hp.trouble.answer_of(hp.trouble.mind_of(id, h), &"order", threat, hp.rng.randf(), hp.d.word.mind)
	hp.log.append(["strangers_lead", String(id), ans])
	if int(visit.stops) < int(_n(_v(), "most_stops", 3.0)) and rough.answers(ans, id, harlan):
		h.erase("stood_in")
		return
	if h.lean != "" and folk.regard != null and harlan != null:
		folk.regard.saw_harlan("cowed" if threat else "settled", h.at, harlan, null, [], false)
		folk.regard.saw_harlan("settled_him", h.at, harlan, folk.folk_man(h.w), [], true)
	_drop_lean()
	if ans in ["backs_off", "mouths_goes"] or int(visit.stops) >= int(_n(_v(), "most_stops", 3.0)):
		_say(id, "strangers.goes", &"", true, harlan)
		rough.pay_up()
		_go("out")
		return
	_say(id, "strangers.laughs", &"", true, harlan)
	h.phase = "gap"
	h.t = 0.0
	h["stirred"] = ans == "escalates"
	for i in (visit.men as Array).size():
		if present(StringName(String(visit.men[i]))):
			_to_bar(StringName(String(visit.men[i])), i)


## The quick word's end (TownTrouble._end): the man it was said to gave way.
func end(_how: String, p: Node3D) -> void:
	if night.on():
		night.end(p)
	else:
		stopped(p)


## One of them won't be told (`ans`, TownTrouble.answer_of): true when it's gone past words, a gun in it.
func answers(ans: String, id: StringName, harlan: Node3D) -> bool:
	return night.escalates(harlan) if night.on() and ans == "escalates" else rough.answers(ans, id, harlan)


## The mind's fear of the deputy, from what they've seen of him tonight.
func fear() -> float:
	return fear_of(visit)


func fear_of(v: Dictionary) -> float:
	if v.is_empty():
		return 0.0
	var m: Dictionary = d.get("mind", {})
	return clampf(_n(m, "stop", 0.12) * (int(v.stops) - int(v.get("argued", 0))) + _n(m, "taken", 0.35) * (v.taken as Array).size() + _n(m, "gun", 0.25) * int(v.guns), 0.0, 1.0)


## The one G would take: badge on, before his eyes within `arrest_m`, and he's leaned on somebody.
func in_front(p: Player) -> HumanBody:
	if p == null or h.is_empty() or not StoryState.has_fact("nolaw.deputy"):
		return null
	var most := _n(d.law, "arrest_m", 2.6)
	for id: StringName in here():
		var m := man(id)
		if _leaned(id) and TownLaw.faced(p, m, most, 25.0):
			return m
	return null


func _leaned(id: StringName) -> bool:
	return (h.lean != "" and h.a == id and bool(h.get("up", false))) or (visit.by as Array).has(String(id))


func _near(p: Node3D) -> bool:
	return p != null and not h.is_empty() and here().any(func(id: StringName) -> bool:
		return man(id).global_position.distance_to(p.global_position) <= _n(d.law, "out_m", 8.0))


## G's words here ("" when it isn't theirs).
func shout_words(p: Node3D) -> String:
	if not _near(p) or not (night.on() or _in_room(p.global_position)):
		return ""
	if in_front(p as Player) != null:
		return "That'll do. You're coming with me."
	return "He stays where he is. Go on home." if night.on() else "That's enough. Drink up and ride on, the lot of you."


func shouted(p: Node3D) -> bool:
	if shout_words(p) == "":
		return false
	var pl := p as Player
	var gun := pl != null and pl.drink != null and pl.drink.gun_out()
	var m := in_front(pl)
	if m == null:
		h.words = int(h.words) + 1
		visit.words = int(visit.words) + 1
		stopped(p, gun)
		return true
	take(m.person_id, p, gun)
	return true


## The deputy means to take him: he comes, he won't, or he lays hands on the deputy. Asked again he's readier to.
func take(id: StringName, p: Node3D, threat := false) -> String:
	var x := hp.trouble.mind_of(id, h)
	x.again = int(_tries.get(id, 0)) * int(_n(d.mind, "again", 2.0))
	_tries[id] = int(_tries.get(id, 0)) + 1
	var ans := hp.trouble.answer_of(x, &"order", threat, hp.rng.randf(), hp.d.word.mind)
	hp.log.append(["strangers_take", String(id), ans])
	match ans:
		"mouths_stays":
			_say(id, "strangers.wont", &"", true, p)
		"escalates":
			if not answers(ans, id, p):
				hp.trouble.escalate(h, id, p)
		_:
			var b := _brain(id)
			if h.lean != "":
				_drop_lean()
			(visit.taken as Array).append(String(id))
			for m: HumanBody in _in_there():
				if not (visit.saw as Array).has(String(m.person_id)):
					(visit.saw as Array).append(String(m.person_id))  # (they see him walked out: the jail's no secret)
			b.own_lines[&"surrender"] = TownScript.words("strangers.comes")
			b.leads = false  # (he answers for himself now: no "Give it up, boys")
			b._surrender()
			b.arrest(p)
			var left := here()
			if not left.is_empty():
				_say(lead(), "strangers.night.goes" if night.on() else "strangers.left_him", id, true, p)
			_go("taken")
	return ans


## TownLaw's word: one of them in the jail, or let go.
func on_law(verb: StringName, id: StringName) -> void:
	if is_one(id):
		if verb == &"let_go":
			night.on_let_go(id)
		elif verb == &"jailed":
			night.lock_up(id)
	if not is_one(id) or visit.is_empty():
		return
	if verb == &"jailed":
		(visit.jailed as Array).append(String(id))
		rough.give_back(id, true)
		_news(&"strangers_jailed", id, &"", _count_words((visit.jailed as Array).size()),
				(visit.saw as Array).map(func(x: String) -> HumanBody: return folk.folk_man(StringName(x))).filter(func(m: HumanBody) -> bool: return m != null), true)
		men.erase(id)  # (the cell's now: TownLaw has him till his time's up)
		_drop_horse(id)
	elif verb == &"let_go":
		(visit.taken as Array).erase(String(id))


## When one jailed is let out (TownLaw.jailed), the folk's absolute hours.
func free_at() -> float:
	return folk.law.sober_until(_n(d.law, "free_h", 12.0))


# --- Out ------------------------------------------------------------------------------------------------

## They go, for `why`: out to their horses.
func _go(why: String) -> void:
	if night.on():
		night.go(why)
		return
	if h.get("lean", "") != "":
		_drop_lean()
	rough.put_up()
	visit.phase = "going"
	visit["why"] = why
	hp.running.erase(h)
	h = {}
	var some := here()
	if why == "ran" and not some.is_empty():
		_say(lead(), "strangers.done", &"", true)
	hp.trouble._release((visit.get("moved", []) as Array).map(func(x: String) -> StringName: return StringName(x)))
	_tell_evening(why)
	hp.log.append(["strangers_go", why])
	for id: StringName in some:
		_to_horse(id)


## The evening as the room has it, told by those in it now and all over town by the morning.
func _tell_evening(why: String) -> void:
	if why == "ran":
		_news(_how(), lead(), &"", _count_words(), [], _how() in [&"strangers_watched", &"strangers_beaten"])
	elif why == "out":
		_news(&"strangers_out", lead(), &"", _count_words(), [], true)
	elif why == "fight" and int(visit.get("shots", 0)) == 0:
		if bool(visit.get("by_harlan", false)):
			_tell(&"strangers_out", StringName(String(visit.men[0])), &"", _count_words(), [], true)
	elif why == "fight":
		_tell(&"strangers_fight", StringName(String(visit.men[0])), &"", _count_words(), [], bool(visit.get("by_harlan", false)))
	# (It came to a fight, and the deputy was asked and never moved: that's told too, or watching's the same as being away.)
	if why == "fight" and _how() == &"strangers_watched" and not bool(visit.get("by_harlan", false)):
		_tell(&"strangers_watched", StringName(String(visit.men[0])), &"", _count_words(), [], true)


## An evening nobody put a stop to, by what the deputy did in it: spoke and was laughed at, was asked and stood there, or
## wasn't by at all. Blows with one of them, and lost: that's neither standing by nor a word laughed at (played blind, #2292:
## "He never moved", of a deputy who'd been knocked cold).
func _how() -> StringName:
	if bool(visit.get("fought", false)):
		return &"strangers_beaten"
	return &"strangers_laughed" if int(visit.stops) > 0 else (&"strangers_watched" if int(visit.stood) > 0 else &"strangers_ran")


func _to_horse(id: StringName) -> void:
	if night.on():
		night._off_home(id)
		return
	var i := (visit.men as Array).find(String(id))
	var s := _horse_spot(i)
	_send(id, s[1], (s[0] as Transform3D).origin + Vector3.UP * 1.3)


func _going_step(dt: float) -> void:
	for id: StringName in men.keys():
		var m := man(id)
		if m == null:
			men.erase(id)
			_drop_horse(id)
			continue
		var b := _brain(id)
		if not m.physiology.alive:
			rough.fell(id)
			continue
		if not m.physiology.is_conscious() or b == null:
			continue  # (he lies where he fell: the doctor, or the morning, sees to him)
		if b.mood == OutlawBrain.Mood.FIGHTING and visit.why != "fight" and int(visit.get("shots", 0)) > 0:
			# (Sent off, and it came to shooting on the way: that's the evening's story, not that they went.)
			_told_over(b.target is Player, id)
			visit.why = "fight"
		if b.arrested_by != null:
			continue  # (on his way to the jail, or stood waiting on the deputy)
		if b.mood == OutlawBrain.Mood.SURRENDERED and _in_room(m.global_position):
			_left_be(id, m, b, dt)
		if b.mood == OutlawBrain.Mood.CALM and (b.agenda.is_empty() or b.agenda[0].do != &"to"):
			_to_horse(id)
		var by: Vector3 = night.off_spot(id)[0] if night.on() else _horse_spot((visit.men as Array).find(String(id)))[1]
		var off := by - m.global_position
		off.y = 0.0
		var away := b.mood in [OutlawBrain.Mood.FLEEING, OutlawBrain.Mood.SURRENDERED] and not _in_room(m.global_position)
		if (off.length() < _n(_places(), "by_horse_m", 2.4) or away) and not folk.daybook.seen_man_at(m.global_position):
			_gone_t[id] = float(_gone_t.get(id, 0.0)) + dt
			if float(_gone_t[id]) >= _n(d.get("after", {}), "gone_s", 3.0):
				hp.log.append(["strangers_gone", String(id)])
				rough.rides_off(id)
				m.queue_free()
				men.erase(id)
				_drop_horse(id)
		else:
			_gone_t[id] = 0.0
	_drop_horse(&"")
	if men.is_empty() and horses.is_empty():
		_settle(String(visit.why))


## The evening told over as a fight: whoever has it that the deputy sent them on their way has that he'd to shoot, instead.
func _told_over(by_harlan: bool, id: StringName) -> void:
	var news := folk.news
	if night.on():
		night.told_over(by_harlan)
		return
	if news == null:
		return
	for i in range(news.records.size() - 1, -1, -1):
		var r: Dictionary = news.records[i]
		if visit.why == "out" and r.get("happen", &"") == &"strangers_out" and int(r.get("day", -1)) == folk.town_day():
			r["happen"] = &"strangers_fight"
			for pid: StringName in news.versions:
				var v: Dictionary = (news.versions[pid] as Dictionary).get(r.id, {})
				if not v.is_empty():
					v["happen"] = &"strangers_fight"
			folk.badge.job.heard_otherwise(int(r.id))
			return
	_tell(&"strangers_fight", id, &"", _count_words(), [], by_harlan)


## Given up, and nobody's come to take him: he walks out to his horse.
func _left_be(id: StringName, m: HumanBody, b: OutlawBrain, dt: float) -> void:
	var p := hp._player()
	var by := p != null and TownBadge.worn() and p.global_position.distance_to(m.global_position) < _n(d.law, "holds_m", 15.0)
	_left_t[id] = 0.0 if by else float(_left_t.get(id, 0.0)) + dt
	if float(_left_t[id]) < _n(d.law, "left_s", 30.0) or m.limp or not m.physiology.can_stand():
		return
	b._set_mood(OutlawBrain.Mood.CALM)
	_to_horse(id)


## `id`'s horse gone with him, once nobody's looking (&"": any left whose man's gone).
func _drop_horse(id: StringName) -> void:
	for o: StringName in horses.keys():
		if (id != &"" and o != id) or men.has(o):
			continue
		var horse: Variant = horses[o]
		if is_instance_valid(horse):
			if folk.daybook.seen((horse as Node3D).global_position + Vector3.UP):
				continue
			var dress: Variant = folk.get_parent().get("street_dress")
			if dress is ValleyStreetDressing:
				(dress as ValleyStreetDressing).horses.erase(horse)
			(horse as Node).queue_free()
		horses.erase(o)


## A scene or the story has the town: they're off, with nothing said. (Hours passing: `hours`.)
func stand_aside(why: String) -> void:
	if why == "hours":
		hours()
	elif not h.is_empty():
		_go("broken")


## The clock jumped: every visit whose hour it went over has been and gone, with nobody to stop what was left of it.
func hours() -> void:
	var now := [folk.town_day(), hp.night_hour()]
	if night.on():
		night.resolve()
		_clear()
		_settle(String(visit.get("why", "hours")))
	if not visit.is_empty() and visit.phase != "planned":
		var why := String(visit.get("why", ""))
		if visit.phase == "in":
			if h.lean != "":
				_drop_lean()
			why = "ran"
			var then := float(_was[1]) if not _was.is_empty() else float(visit.h)
			rough.slept(int(visit.day), then)
			_been(int(visit.day), then, _how())
		_clear()
		_settle(why)
	var from: Array = _was if not _was.is_empty() else now
	for w in range(week_of(int(from[0])), week_of(int(now[0])) + 1):
		if had.has(w):
			continue
		var x := rough.living(draw(folk.run_seed, w, d))
		if x.is_empty() or not _before(from, [x.day, x.h]) or not _before([x.day, float(x.h) + _stay_h()], now):
			continue
		visit = _fresh(x)
		if folk._story_on() or not (folk._murder_data.is_empty() or StoryState.has_fact("nolaw.murder")):
			_settle("missed")
			continue
		visit.done = (d.leans.order as Array).filter(func(w: Variant) -> bool: return w is String and not w in ["beat", "guns"])
		rough.slept(int(x.day), float(x.h) + _stay_h())
		_been(int(x.day), float(x.h) + _stay_h(), &"strangers_ran")
		_settle("ran")
	if not visit.is_empty() and visit.phase == "planned" and int(visit.day) != int(now[0]):
		_settle("missed")
	night.hours(now)
	_was = now


## How long a visit nobody stops takes (h).
func _stay_h() -> float:
	var v := _v()
	var s := _n(v, "drink_s", 45.0)
	for w: Variant in d.leans.order:
		s += lean_s(String((w as Array)[0] if w is Array else w)) + _n(v, "gap_s", 18.0)
	return s / 112.5


static func _before(a: Array, b: Array) -> bool:
	return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and float(a[1]) <= float(b[1]))


## Everyone of theirs out of the world at once (nobody watched the hours go).
func _clear() -> void:
	for id: StringName in men.keys():
		if man(id) != null and not man(id).physiology.alive:
			rough.fell(id)
			continue
		if man(id) != null and not (folk.law != null and folk.law.kept.values().any(func(e: Dictionary) -> bool: return String(e.whom) == String(id))):
			if not man(id).physiology.is_conscious() or _brain(id) != null and _brain(id).mood == OutlawBrain.Mood.SURRENDERED:
				rough.give_back(id, false)  # (left on the floor, or with his hands up: his pockets were gone through)
			else:
				rough.rides_off(id)
			man(id).queue_free()
	men.clear()
	while not rough.goes.is_empty():
		rough._come_off(0)
	for o: StringName in horses:
		if is_instance_valid(horses[o]):
			(horses[o] as Node).queue_free()
	horses.clear()
	hp.trouble._release((visit.get("moved", []) as Array).map(func(x: String) -> StringName: return StringName(x)))


# --- What's told ------------------------------------------------------------------------------------------

func _count_words(n := -1) -> String:
	return ["none", "one", "two men", "three men"][clampi(n if n >= 0 else (visit.men as Array).size(), 0, 3)]


## A record of `verb` as TownHappenings makes one, held by whoever saw him and by `also`; the whole evening's, by
## everyone in the room. Its id.
func _news(verb: StringName, id: StringName, whom: StringName, over: String, also: Array, harlan: bool) -> int:
	return _tell(verb, id, whom, over, also, harlan) if man(id) != null else 0


## (Of one who may be dead or gone by now.)
func _tell(verb: StringName, id: StringName, whom: StringName, over: String, also: Array, harlan: bool) -> int:
	if folk.news == null or man(id) == null:
		return 0
	var in_it: Array = also.filter(func(m: HumanBody) -> bool: return m != null)
	if verb in TownDeputy.STRANGERS or verb in [&"strangers_guns", &"strangers_fight", &"strangers_back"]:
		in_it.append_array(_in_there())
	var at := man(id).global_position
	var r := folk.news.happen(verb, man(id), folk.folk_man(whom) if whom != &"" else null, at, over, in_it, [man(id)], hp._harlan_now() if harlan else null)
	_dated(r)
	return int(r.id)


## `id`'s the one being leaned on.
func leaning_on(id: StringName) -> bool:
	return id != &"" and h.get("w", &"") == id


## The townsfolk in the room, awake.
func _in_there() -> Array[HumanBody]:
	var out: Array[HumanBody] = []
	for pid: StringName in folk.people:
		var m := folk.folk_man(pid)
		if m != null and m.physiology.is_conscious() and _in_room(m.global_position):
			out.append(m)
	return out


## Its night in every version of it ("last night"; TownNews.night_of).
func _dated(r: Dictionary) -> void:
	if r.is_empty():
		return
	for pid: StringName in folk.news.versions:
		var v := folk.news.version_of(pid, int(r.id))
		if not v.is_empty():
			v["day"] = int(r.day)
			v["hour"] = float(r.hour)


## An evening of theirs nobody (you) was by for: told by whoever the day's book had in the saloon then, and, a night gone
## by since, by the rest of the town as they heard it.
func _been(day: int, hour: float, verb: StringName, whom := &"", over := "") -> void:
	hp.log.append(["strangers_been", day, snappedf(hour, 0.01), String(verb)])
	if folk.news == null:
		return
	var r := folk.news._new_record(&"rough", folk.roster.hall_point(String(_places().hall), (_places().bar as Array)[0]))
	r.merge({"day": day, "hour": fmod(hour, 24.0), "rough": true, "happen": verb, "over": over if over != "" else _count_words(), "harlan": false,
			"who": StringName(String(visit.men[0])), "whom": whom}, true)
	var saw: Array[StringName] = []
	for pid: StringName in folk.news._town():
		var b := folk.block_now(folk._person(pid), fmod(hour, 24.0))
		if b.has("at") and String(folk.spot(b.at).get("hall", "")) == String(_places().hall):
			folk.news.happen_to(pid, int(r.id), r.who)
			saw.append(pid)
	if saw.is_empty():
		return
	if day < folk.town_day():
		for pid: StringName in folk.news._town():
			if folk.news.version_of(pid, int(r.id)).is_empty():
				folk.news._told(saw[hp.rng.randi() % saw.size()], pid, int(r.id))
	_dated(r)


# --- Saved, and the bridge's ------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"dead": rough.to_dict(), "night": night.to_dict(), "had": had.duplicate(), "visit": visit.duplicate(true) if visit.get("phase", "") == "planned" else {}}


func from_dict(s: Dictionary) -> void:
	_clear()
	hp.running.erase(h)
	h = {}
	visit = (s.get("visit", {}) as Dictionary).duplicate(true)
	rough.from_dict(s.get("dead", {}))
	night.from_dict(s.get("night", {}))
	had = {}
	for k: Variant in s.get("had", {}):
		had[int(k)] = s.had[k]
	_was = []
	_tries.clear()
	_gone_t.clear()
	_left_t.clear()


func report() -> Dictionary:
	var where := {}
	for id: StringName in men:
		var m := man(id)
		var b := _brain(id)
		where[String(id)] = {"at": m.global_position.snappedf(0.1), "mood": OutlawBrain.MOOD_NAMES[b.mood]} if m != null and b != null else {}
	var x := h.duplicate()
	x.erase("gesture")
	return {"visit": visit.duplicate(true), "had": had.duplicate(), "dead": rough.dead.duplicate(), "goes": rough.goes.duplicate(true), "men": where, "h": x, "fear": fear(), "night": {"owed": night.owed, "last": night.last, "comers": night.comers()},
			"draw": draw(folk.run_seed, week_of(folk.town_day()), d)}
