class_name StrangersNight
extends RefCounted
## Strangers in town, the night after (#2292; docs/briefs/strangers-in-town.md, step 3), held by TownStrangers (`night`):
## one of them in the jail and his friends clear away, they come back for him that night, to the jail and not the saloon.
## Numbers: config/strangers.json `friends`; lines: docs/scripts/town.json, scene `strangers`, `strangers.night.*`.
## - **Owed** as the evening's over (`owe`): who's in there, who got away with his gun and his health, what they'd seen of
##   the deputy, and the hour (seeded). Saved. Let him go before then and nobody has a reason to come.
## - **Who comes, and how far he'd go** is each man's own (`will`): his nerve and his luck that night, less what he's seen of
##   you, that evening and since; a green one goes where another leads. They call to him; past `door_at` they'll kick the
##   door in; past `guns_at`, with their guns still on them, they'll draw on a man in the way of it. Asked again at every step.
## - **At the jail** (`step`): calling, the door (real kicks on the jail's own door: Doors.kicked), one goes in for the ring by
##   the guard room's table, the gate, the cell, and out with him. What stops them: a word (T, "He stays"), a shake of the
##   head, standing in the doorway, a gun, taking one (G); or he's let go, or "Wait there, I'll get him".
## - **The town asleep**: the door going in, or a shot, and those near enough wake; the two readiest come out to look
##   (`_wakes`), and that's more eyes than they'd counted on. The rest heard it from their beds.
## - **Nobody there** (`resolve`): the same minds with nobody in their way; the door's broken and the cell's empty by morning,
##   or they thought better of it, and the town says which. Asleep in the jail itself, you wake (`wakes_in_h`).


var s: TownStrangers
## {day, h, whom: [ids in the jail], men: [ids who may come], armed: [ids], seen (their fear of you from the evening), luck: {id: -1..1}}; {} none.
var owed := {}
## How the last one went: {day, how, whom, talked}.
var last := {}
var _legs: Array = []
var _leg_t := 0.0
var _boast := {}
## Let go from his cell with nobody come for him: on his way out of town, gone once you're not looking. id -> HumanBody.
var loose := {}


func _init(owner: TownStrangers) -> void:
	s = owner


func _f() -> Dictionary:
	return s.d.get("friends", {})


func _n(k: String, dflt: float) -> float:
	return float(_f().get(k, dflt))


func on() -> bool:
	return bool(s.visit.get("night", false))


# --- What's owed ------------------------------------------------------------------------------------------------

## Those of the evening `v` who rode off with a friend of theirs still in the jail.
func owe(v: Dictionary) -> void:
	if bool(v.get("night", false)):
		return
	var whom := (v.jailed as Array).filter(func(id: String) -> bool: return key_of(StringName(id)) != "")
	var men := (v.get("off", []) as Array).filter(func(id: String) -> bool: return not whom.has(id) and not s.rough.dead.has(StringName(id)))
	if whom.is_empty() or men.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.folk.run_seed, int(v.day), "friends"])
	var at: Array = _f().get("hours", [22.2, 23.2])
	var luck := {}
	for id: String in men:
		luck[id] = snappedf(r.randf_range(-1.0, 1.0), 0.001)
	owed = {"day": int(v.day), "h": snappedf(r.randf_range(float(at[0]), float(at[1])), 0.01), "whom": whom, "men": men, "luck": luck,
			"armed": (v.get("armed", []) as Array).duplicate(), "seen": snappedf(s.fear_of(v), 0.001)}
	s.hp.log.append(["friends_owed", owed.duplicate(true)])


## TownLaw's book: the key `id` is kept by, "" if he isn't.
func key_of(id: StringName) -> String:
	if s.folk.law != null:
		for k: String in s.folk.law.kept:
			if String(s.folk.law.kept[k].whom) == String(id):
				return k
	return ""


## Those of `whom` still in the cells.
func still_in() -> Array:
	return (_of().get("whom", []) as Array).filter(func(id: String) -> bool: return key_of(StringName(id)) != "")


func _of() -> Dictionary:
	return s.visit.owed if on() else owed


## How much he has the stomach for, with what he's seen of you by now.
func will(id: StringName) -> float:
	var o := _of()
	var c := float((s.card(id).get("dials", {}) as Dictionary).get("nerve", 0.6))
	var fear := float(o.get("seen", 0.0)) + (s.fear() if on() else 0.0) + _n("eyes", 0.1) * (s.visit.get("out", []) as Array).size()
	return c + _n("luck", 0.12) * float((o.get("luck", {}) as Dictionary).get(String(id), 0.0)) - _n("fear", 0.6) * fear


## Who'd come tonight, the readiest first: by his own mind, and a green one if there's another to follow.
func comers() -> Array:
	var some: Array = (_of().get("men", []) as Array).duplicate()
	some.sort_custom(func(a: String, b: String) -> bool: return will(StringName(a)) > will(StringName(b)))
	var out: Array = []
	for id: String in some:
		if will(StringName(id)) + (_n("follows", 0.35) if not out.is_empty() and s._role(StringName(id)) == "green" else 0.0) >= _n("comes_at", 0.3):
			out.append(id)
	return out


## Who decides for them, and whether he'd go as far as `step` ("door_at", "guns_at", "fires_at").
func dares(step_at: String) -> bool:
	var id := s.lead() if on() else (StringName(comers()[0]) if not comers().is_empty() else &"")
	return id != &"" and will(id) >= _n(step_at, 0.5)


## Let out of his cell by the deputy with his friends yet to come for him: with nobody left to come for, they don't, and the
## town has it that he let him go.
func _let_him_go(id: StringName) -> void:
	var for_him: bool = not owed.is_empty() and (owed.whom as Array).has(String(id))
	let_go(id)
	if not for_him or s.folk.news == null:
		return
	var m: Variant = loose.get(id)
	var r := s.folk.news.happen(&"strangers_let_go", null, null, door_at(), "one", [], [m] if is_instance_valid(m) else [], s.hp._harlan_now())
	r["who"] = id
	r["harlan"] = true  # (nobody else has the key)
	for pid: StringName in s.folk.news.versions:
		var v := s.folk.news.version_of(pid, int(r.id))
		if not v.is_empty():
			v.merge({"who": id, "harlan": true}, true)
	_morning_has(r, [])
	s._dated(r)


func let_go(id: StringName) -> void:
	if not owed.is_empty() and (owed.whom as Array).has(String(id)):
		(owed.whom as Array).erase(String(id))
		if (owed.whom as Array).is_empty():
			s.hp.log.append(["friends_off", "let_go"])
			owed = {}


## Each look (half a second): is it time?
func look(p: Node3D) -> void:
	_cell_talk(p)
	for id: StringName in loose.keys():
		var m: Variant = loose[id]
		if not is_instance_valid(m) or (_flat((m as HumanBody).global_position, door_at()) > 15.0 and not s.folk.daybook.seen_man_at((m as HumanBody).global_position)):
			if is_instance_valid(m):
				(m as Node).queue_free()
			loose.erase(id)
	if owed.is_empty() or not s.visit.is_empty():
		return
	if still_in().is_empty():
		owed = {}
		return
	var now := [s.folk.town_day(), s.hp.night_hour()]
	if TownStrangers._before(now, [owed.day, owed.h]):
		return
	if int(now[0]) != int(owed.day) or float(now[1]) > float(owed.h) + _n("late_h", 1.5):
		resolve()
		return
	if comers().is_empty():
		_over("nobody")
		return
	if not s.hp._free_to_start():
		return
	if p == null or p.global_position.distance_to(door_at()) > _n("live_m", 140.0):
		if float(now[1]) > float(owed.h) + _n("takes_h", 1.0):
			resolve()  # (you're a long way off: it's gone as it would with nobody there)
		return
	_come()


# --- The jail ------------------------------------------------------------------------------------------------------

func _pt(local: Array) -> Vector3:
	return s.folk.hall_point("jail", local)


func _out_pt(ab: Array) -> Vector3:
	return s.folk.roster.lot_point("jail", float(ab[0]), float(ab[1]))


func _spots() -> Dictionary:
	return _f().get("spots", {})


func door_at() -> Vector3:
	return s.folk.law.jail_door()


func _doors() -> Doors:
	return Doors.find(s.folk.get_tree()) if s.folk.is_inside_tree() else null


## The jail's leaf nearest `at` (its front door by default).
func leaf(at := Vector3.INF) -> DoorLeaf:
	var doors := _doors()
	if doors == null:
		return null
	if at == Vector3.INF:
		return doors.door_of(&"jail", door_at())
	var best: DoorLeaf = null
	for l: DoorLeaf in doors.leaves:
		if l.building == s.folk.halls.get("jail") and l.middle().distance_to(at) < 1.6 and (best == null or l.middle().distance_to(at) < best.middle().distance_to(at)):
			best = l
	return best


## A man can walk in at the front: it stands open, it's broken, or it's only on its latch.
func open_in_front() -> bool:
	var l := leaf()
	return l == null or l.broken() or not l.is_shut() or (l.kick != null and l.kick.burst) or l.lock in [&"none", &"latch"]


## Is he stood in the doorway?
func in_doorway(p: Node3D) -> bool:
	if p == null or (p is Player and (p as Player).wounds != null and not (p as Player).wounds.physiology.is_conscious()):
		return false
	var at := door_at()
	return Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() <= _n("doorway_m", 1.7)


# --- They come ---------------------------------------------------------------------------------------------------------

func _come() -> void:
	var from := _from()
	if from == Vector3.INF:
		return  # (you're watching both ends of the street: they wait on you)
	var ids := comers()
	var o := owed
	s.visit = s._fresh({"day": int(o.day), "h": float(o.h), "men": ids})
	s.visit.merge({"night": true, "phase": "in", "owed": o, "from": from, "out": [], "heard": []}, true)
	s.h = {"kind": "strangers", "night": true, "tell": "friends", "phase": "come", "t": 0.0, "a": StringName(ids[0]), "b": StringName(ids[0]), "w": &"", "heat": 0.3,
			"stayed": false, "escalated": "", "words": 0, "gesture": HeadGesture.new(), "at": from, "lean": "", "up": false, "say_t": 0.0, "turn": 0,
			"asked": false, "waits": 0.0, "stood_t": 0.0}
	for i in ids.size():
		var id := StringName(String(ids[i]))
		var side := (door_at() - from).cross(Vector3.UP).normalized()
		s._put_man(id, from + side * (1.1 * i), door_at(), (o.armed as Array).has(ids[i]))
		s.rough.money().comes_with(id, 0)
	s.hp.running.append(s.h)
	s.h.a = s.lead()
	s.h.b = s.h.a
	for i in ids.size():
		_to_front(StringName(String(ids[i])))
	owed = {}
	s.hp.log.append(["friends_come", ids])


## Where they walk in from: along the street or round behind it, unseen, or INF.
func _from() -> Vector3:
	for ab: Array in _spots().get("from", [[48.0, -6.0], [-40.0, -6.0]]):
		var at := _out_pt(ab)
		if not s.folk.daybook.seen_man_at(at) and not s.folk.daybook.seen_man_at(at + Vector3(1.5, 0, 1.5)):
			return at
	return Vector3.INF


func _to_front(id: StringName) -> void:
	var some: Array = s.visit.men
	var lead := s.lead()
	var i := 0 if id == lead else 1 + some.filter(func(x: String) -> bool: return StringName(x) != lead).find(String(id))
	var ab: Array = (_spots().get("front", [[5.5, -2.4], [3.4, -2.8], [7.6, -2.8]]) as Array)[clampi(i, 0, 2)]
	s._send(id, _out_pt(ab), door_at() + Vector3.UP * 1.5, 0.9)


# --- Each step -------------------------------------------------------------------------------------------------------------

func step(delta: float, harlan: Node3D) -> void:
	var h := s.h
	h.t = float(h.t) + delta
	if s.here_or_not().any(func(id: StringName) -> bool: return s._brain(id).mood in [OutlawBrain.Mood.FIGHTING, OutlawBrain.Mood.RELOADING,
			OutlawBrain.Mood.FLEEING, OutlawBrain.Mood.TENDING]):
		if h.phase != "fight":
			s.hp.log.append(["strangers_fight"])
			_put_up()
		h.phase = "fight"
		h.t = 0.0
		if harlan != null and s.here_or_not().any(func(id: StringName) -> bool: return s._brain(id).target == harlan):
			s.visit["by_harlan"] = true
		return
	if s.rough.at_fists():
		if h.phase != "fists":
			h["was"] = h.phase
		h.phase = "fists"
		h.t = 0.0
		return
	if s.here().is_empty():
		go("broken")
		return
	h.a = s.lead()
	h.b = h.a
	h.at = _nearest_to(harlan)
	match String(h.phase):
		"fight":
			go("fight")
			return
		"fists":
			h.phase = h.get("was", "call")
			h.kick_t = 2.0
			if not s.rough.beat_you(harlan):
				stopped(harlan, true)
			return
	h.heat = float((_f().get("heat", {}) as Dictionary).get(String(h.phase), 0.5))
	if h.phase != "come" and not h.has("met") and _met(harlan):
		h["met"] = true
		s.visit["met"] = true
	var by := s.hp.trouble._harlan_answers(h, s.here().map(func(id: StringName) -> HumanBody: return s.man(id)), {"gun_m": s._n(s.d.answers, "gun_m", 10.0),
			"between_m": 0.0, "shake_m": 6.0, "nod_heat": 0.0}, delta, harlan, h.at, h.at)
	if by in ["cowed", "shake"]:
		stopped(harlan, by == "cowed")
		return
	if float(h.waits) > 0.0:
		_waits_step(delta, harlan)
		return
	if h.lean == "guns":
		_guns_step(delta, harlan)
		return
	match String(h.phase):
		"come":
			if _flat(s.man(h.a).global_position, _out_pt((_spots().front as Array)[0])) < 2.5 or float(h.t) > _n("walk_s", 70.0):
				h.phase = "call"
				h.t = 0.0
				h.say_t = 99.0
		"call":
			_call_step(delta, harlan)
		"door":
			_door_step(delta, harlan)
		"in", "out":
			_in_step(delta, harlan)


## Up to them, with the badge on: near enough to talk to, and to answer for what's done.
func _met(p: Node3D) -> bool:
	return s.hp.trouble._deputy_by(p, s.h.at, _n("ask_m", 12.0)) \
			and (_flat(p.global_position, s.h.at) < _n("near_m", 5.0) or s.folk.daybook.seen_man_at(s.h.at))


func _nearest_to(p: Node3D) -> Vector3:
	var best := s.man(s.h.a).global_position
	if p != null:
		for id: StringName in s.here():
			var at := s.man(id).global_position
			if at.distance_to(p.global_position) < best.distance_to(p.global_position):
				best = at
	return best


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _prisoner() -> StringName:
	var some := still_in()
	return StringName(String(some[0])) if not some.is_empty() else &""


## The deputy's come up to them, before or after they've started on the door: they say what they're here for, once.
func _ask(harlan: Node3D) -> void:
	var h := s.h
	if bool(h.asked) or not _met(harlan) or _says(h.a, "asks", &"", true, harlan) == "":
		return
	h.asked = true
	h.say_t = 0.0
	if h.phase == "call":
		h.t = 0.0
	else:
		h.kick_t = maxf(float(h.get("kick_t", 0.0)), _n("ask_s", 8.0))
	s.hp.log.append(["asked", "friends", String(h.a)])
	s.hp.trouble.tell_keys(h, harlan)


## They call to him, and he answers from his cell; a deputy who's by is asked for him.
func _call_step(delta: float, harlan: Node3D) -> void:
	var h := s.h
	_ask(harlan)
	s._say_in_turn(delta, func() -> void:
		if bool(h.asked):
			_once("asks.%d", h.a, &"", harlan)
		elif int(h.turn) % 2 == 0:
			_once("call.%d", h.a, _prisoner(), s.man(_prisoner()))
		else:
			_once("cell.%d", _prisoner(), h.a, s.man(h.a)))
	if float(h.t) >= _n("call_s", 35.0):
		if dares("door_at"):
			_phase("door")
			_says(h.a, "door.0", &"", true, harlan if bool(h.asked) else null)
		else:
			_says(h.a, "not_worth", _prisoner(), true, s.man(_prisoner()))
			go("called")


## A line of the night's (`strangers.night.<k>`), in the words of a man come by himself (`.alone.`) if he is.
func _says(id: StringName, k: String, other: StringName, must: bool, at: Node = null) -> String:
	var n: int = (s.visit.men as Array).size() if on() else ((owed.men as Array).size() if not owed.is_empty() else int(last.get("n", 2)))
	var alone := "strangers.night.alone." + k
	return s._say(id, alone if n == 1 and not TownScript.words(alone).is_empty() else "strangers.night." + k, other, must, at)


## The next line of a run of them (`line` with its number to come), each said once a night.
func _once(line: String, id: StringName, other: StringName, at: Node) -> void:
	var n: Dictionary = s.h.get_or_add("told", {})
	n[line] = int(n.get(line, 0)) + 1
	_says(id, line % int(n[line]), other, false, at)


func _phase(k: String) -> void:
	s.h.phase = k
	s.h.t = 0.0
	s.h.stood_t = 0.0
	s.h.say_t = 0.0
	if k == "door":
		s.visit.by = (s.visit.men as Array).duplicate()  # (they've started on the county's door: any of them's his to take)
	s.hp.log.append(["friends", k])


## Whoever does the kicking, and goes in: the hothead, else the one who leads.
func _strong() -> StringName:
	for id: StringName in s.here():
		if s._role(id) == "hothead" and (s.visit.men as Array).has(String(id)):
			return id
	return s.lead()


func _door_step(delta: float, harlan: Node3D) -> void:
	var h := s.h
	var id := _strong()
	if open_in_front():
		if leaf() != null and leaf().kick != null and leaf().kick.burst:
			s.visit["burst"] = true
			_wakes("door")
		h["who"] = id
		_phase("in")
		_says(h.a, "in", id, false, s.man(id))
		_legs = _way_in()
		_leg_t = 0.0
		return
	_ask(harlan)
	if _in_the_way(delta, harlan):
		return
	var at := _out_pt(_spots().get("kick", [5.5, -0.35]))
	if h.get("kicker", &"") != id:
		h["kicker"] = id
		h["kick_t"] = 2.0
		_walk(id, at, door_at())
	h.kick_t = float(h.kick_t) - delta
	if float(h.kick_t) <= 0.0 and _flat(s.man(id).global_position, at) < 0.9:
		h.kick_t = _n("kick_s", 5.0) * s.hp.rng.randf_range(0.85, 1.15)
		_kick(id)
		if int(h.get("kicks", 0)) >= int(_n("kicks_most", 14.0)):
			go("held_door")
			return
	elif float(h.kick_t) < -8.0:
		_walk(id, at, door_at())
		h.kick_t = 3.0
	s._say_in_turn(delta, func() -> void: _once("door.%d", h.a, id, s.man(id)), 1.6)


func _kick(id: StringName) -> void:
	var m := s.man(id)
	var l := leaf()
	var doors := _doors()
	if m == null or l == null or doors == null:
		return
	s.h["kicks"] = int(s.h.get("kicks", 0)) + 1
	var at := l.middle()
	var dir := at - m.global_position
	dir.y = 0.0
	dir = dir.normalized()
	m.face(at)
	var b := s._brain(id)
	if not b.agenda.is_empty():
		var post: Dictionary = b.agenda[0]
		post["pose"] = &"kick"
		s.hp._later.append([0.5, func() -> void: post.erase("pose")])
	s.visit["kicked"] = int(s.visit.get("kicked", 0)) + 1
	var boot := m.global_position.y + 0.95
	var r := doors.kicked(l, Vector3(at.x, boot, at.z), dir, _n("kick_j", 420.0), boot, m)
	Events.noise.emit(at, _n("kick_m", 45.0), &"crash", m)
	s.hp.log.append(["friends_kick", String(id), int(s.h.kicks), String(r.get("stage", ""))])
	_runs_for_you()


## Stood in the doorway, or in the road of the one who's gone in: he's told to shift, and then it's their own minds.
func _in_the_way(delta: float, p: Node3D) -> bool:
	var h := s.h
	var there := in_doorway(p) if h.phase == "door" else _blocks(p)
	if not there:
		h.stood_t = maxf(float(h.stood_t) - delta, 0.0)
		return false
	if float(h.stood_t) <= 0.0 and float(h.t) < 2.5:
		return true  # (what he means to do is out of his mouth first)
	if float(h.stood_t) <= 0.0:
		s._say(h.a if h.phase == "door" else h.who, "strangers.night.stand", &"", true, p)
		s.visit["met"] = true
	h.stood_t = float(h.stood_t) + delta
	if float(h.stood_t) < _n("stand_s", 9.0):
		return true
	h.stood_t = 0.0
	s.hp.log.append(["friends_stood", String(h.phase)])
	stopped(p, false, true)
	return true


func _blocks(p: Node3D) -> bool:
	var m := s.man(s.h.get("who", &""))
	if m == null or p == null or _legs.is_empty() or p.global_position.distance_to(m.global_position) > 1.8:
		return false
	var on := (_legs[0].at as Vector3) - m.global_position
	var to := p.global_position - m.global_position
	var dir := Vector2(on.x, on.z).normalized()
	var off := Vector2(to.x, to.z)
	return dir.dot(off) > 0.0 and absf(dir.cross(off)) < 0.7  # (square in his road, not beside it)


# --- In, and out with him ------------------------------------------------------------------------------------------------------

func _way() -> Array:
	return (_spots().get("way", []) as Array).map(func(x: Array) -> Vector3: return _pt(x))


## To the ring, the gate and the cell of the first of them still in.
func _way_in() -> Array:
	var out: Array = []
	var way := _way()
	for i in way.size():
		out.append({"at": way[i], "do": "keys" if i == int(_spots().get("keys", 3)) else ""})
	out[-1]["do"] = "cell"
	out[-1].at = _by_cell(_prisoner())
	return out


## Before the door of `id`'s cell, in the corridor.
func _by_cell(id: StringName) -> Vector3:
	var slot := int((s.folk.law.kept.get(key_of(id), {}) as Dictionary).get("slot", 0))
	return _pt((_spots().get("cells", []) as Array)[clampi(slot, 0, 2)])


func _way_out(from_cell: Vector3) -> Array:
	var out: Array = []
	if from_cell != Vector3.INF:
		out.append({"at": from_cell, "do": ""})
	var way := _way()
	way.reverse()
	for x: Vector3 in way.slice(1):
		out.append({"at": x, "do": ""})
	out.append({"at": _out_pt((_spots().front as Array)[0]), "do": "out"})
	return out


## Straight to `at`, the way the jail's rooms go (the town's walking map stops at its door).
func _walk(id: StringName, at: Vector3, face: Vector3) -> void:
	var b := s._brain(id)
	if b == null:
		return
	b.agenda = [{"do": &"to", "at": at, "face": face, "near": 0.9}]
	b._step_started = true
	b._step_time = 0.0
	b._stuck = 0.0
	b._route = [at] as Array[Vector3]


func _in_step(delta: float, harlan: Node3D) -> void:
	var h := s.h
	var id := StringName(h.who)
	if not s.present(id):
		# (The one who'd gone in is taken or down: another goes, or it's over.)
		if h.phase == "out" and s.here().any(func(x: StringName) -> bool: return not (s.visit.men as Array).has(String(x))):
			h.who = s.here().filter(func(x: StringName) -> bool: return not (s.visit.men as Array).has(String(x)))[0]
			return
		if dares("door_at"):
			h.who = _strong()
			_legs = _way_in()
		else:
			go("taken")
		return
	if _in_the_way(delta, harlan):
		_walk(id, s.man(id).global_position, harlan.global_position + Vector3.UP * 1.5)
		_leg_t = 0.0
		return
	var behind := _freed().filter(func(x: StringName) -> bool: return x != id and (s.man(x).global_position.distance_to(s.man(id).global_position) > 3.5 if not _legs.is_empty() else _inside(s.man(x).global_position)))
	if not behind.is_empty() and float(h.t) < 45.0:
		# (He waits on the man he came for.)
		if _leg_t > 0.0:
			_walk(id, s.man(id).global_position, s.man(behind[0]).global_position + Vector3.UP * 1.5)
			_leg_t = 0.0
		return
	if _legs.is_empty():
		_got_him()
		return
	var leg: Dictionary = _legs[0]
	if _leg_t <= 0.0:
		_walk(id, leg.at, (leg.at as Vector3) + ((leg.at as Vector3) - s.man(id).global_position))
	_leg_t += delta
	var l := leaf(s.man(id).global_position + (((leg.at as Vector3) - s.man(id).global_position).normalized() * 1.0))
	if l != null and l.is_shut() and h.phase == "in" and not l.cell:
		_doors().open(l, s.man(id))
	var there := _flat(s.man(id).global_position, leg.at) < 0.55
	if there and leg.do == "keys" and float(h.get("keys_t", 0.0)) < _n("keys_s", 5.0):
		h["keys_t"] = float(h.get("keys_t", 0.0)) + delta
		for k: StringName in [&"jail", &"cells"]:
			_doors().give_key(String(id), k)  # (the deputy's ring)
		return
	if not there and _leg_t > 9.0 and not s.folk.daybook.seen_man_at(s.man(id).global_position) and not s.folk.daybook.seen_man_at(leg.at):
		s.man(id).global_position = leg.at  # (caught on a door's edge, and nobody to see him got off it)
		there = true
	if not there:
		if _leg_t > 14.0:
			_leg_t = 0.0
		return
	_legs.pop_front()
	_leg_t = 0.0
	for d: DoorLeaf in _doors().leaves:
		if d.building == s.folk.halls.get("jail"):
			_doors()._opened_by_folk.erase(d)  # (he doesn't stop to shut them after him)
	if leg.do == "cell":
		_free_him(id)


## His cell opened, and he's his own man again.
func _free_him(by: StringName) -> void:
	var id := _prisoner()
	if id == &"":
		_phase("out")
		_legs = _way_out(Vector3.INF)
		return
	var cell := s.man(id)
	var l := leaf(_cell_door(id))
	if l != null:
		_doors().open(l, s.man(by))
	var m := s.folk.law.taken_out(key_of(id))
	if m == null:
		m = cell
	s.hp.log.append(["friends_freed", String(id)])
	(s.visit.get_or_add("freed", []) as Array).append(String(id))
	if m != null:
		s.men[id] = m
		_his_own_man(id)
		_says(id, "freed", by, true, s.man(by))
		s.hp._later.append([_n("door_opens_s", 1.8), func() -> void:
			if on() and s.present(id):
				_out_he_walks(id)])
	if _prisoner() != &"":
		_legs = [{"at": _by_cell(_prisoner()), "do": "cell"}]
		return
	_phase("out")
	_legs = _way_out(Vector3.INF)


## His hands his own, and nobody's prisoner.
func _his_own_man(id: StringName) -> void:
	var b := s._brain(id)
	if b == null or not s.man(id).physiology.is_conscious():
		return
	b.arrested_by = null
	b.follow = false
	b._free_to = Vector3.INF
	b._set_mood(OutlawBrain.Mood.CALM)
	b.relations.most = Relations.Stance.WARNING
	s.man(id).set_pose(&"stand")


func _cell_door(id: StringName) -> Vector3:
	var slot := int((s.folk.law.kept.get(key_of(id), {}) as Dictionary).get("slot", 0))
	return _pt([8.09, 0.61, [16.22, 18.66, 21.1][clampi(slot, 0, 2)]])


## Those let out so far, their own men and on their feet.
func _freed() -> Array:
	return (s.visit.get("freed", []) as Array).map(func(x: String) -> StringName: return StringName(x)).filter(func(x: StringName) -> bool: return s.present(x))


## Out of his cell and the way they came in, to the front.
func _out_he_walks(id: StringName) -> void:
	var at := s.man(id).global_position
	var route: Array[Vector3] = [Vector3(_pt((_spots().cells as Array)[0]).x, at.y, at.z)]
	for x: Dictionary in _way_out(Vector3.INF):
		route.append(x.at)
	_walk(id, _out_pt((_spots().front as Array)[2]), door_at())
	s._brain(id)._route = route


func _got_him() -> void:
	_says(s.h.a, "got_him", &"", true)
	go("broke")


## One of them put in a cell: it's shut on him, and the gate, however they were left.
func lock_up(id: StringName) -> void:
	if _doors() == null or key_of(id) == "":
		return
	for d: DoorLeaf in [leaf(_cell_door(id)), leaf(_pt([7.34, 0.61, 14.45]))]:
		if d != null and not d.is_shut():
			_doors().lock(d)


# --- What the deputy does -----------------------------------------------------------------------------------------------------------

## Told no (G, a shake of the head, stood in the door), or a gun out: the one who leads makes up his mind. `stood`: he
## wouldn't shift, and there's no talking past that: they've to go through him or go.
func stopped(harlan: Node3D, threat := false, stood := false) -> void:
	var h := s.h
	s.visit.stops = int(s.visit.stops) + 1
	s.visit["met"] = true
	h.waits = 0.0
	if threat:
		s.visit.guns = int(s.visit.guns) + 1
	var id := s.lead()
	var ans := s.hp.trouble.answer_of(s.hp.trouble.mind_of(id, h), &"order", threat, s.hp.rng.randf(), mind())
	s.hp.log.append(["friends_stopped", String(h.phase), threat, stood, ans, snappedf(will(id), 0.01)])
	if not threat and not stood and int(s.visit.stops) == 1 and not (ans == "escalates" and _armed(id) and dares("guns_at")):
		ans = "mouths_stays"  # (he's ridden back all this way: he'll argue it, if he only goes home after)
		s.visit["argued"] = 1  # (and it hasn't put the wind up him: `TownStrangers.fear_of`)
	if stood and ans in ["mouths_stays", "mouths_goes"]:
		ans = "escalates" if dares("guns_at") else "mouths_goes"
	if ans in ["backs_off", "mouths_goes"] or int(s.visit.stops) >= int(_n("most_stops", 4.0)):
		give_up(harlan)
	elif ans == "escalates" and escalates(harlan):
		pass
	else:
		_says(id, "wont", &"", true, harlan)
		if h.phase == "call":
			h.t = maxf(float(h.t), _n("call_s", 35.0) - 8.0)


## The quick word's mind, with a threat weighed as men who came ready for one would.
func mind() -> Dictionary:
	return (s.hp.d.word.mind as Dictionary).merged(_f().get("mind", {}), true)


func give_up(harlan: Node3D) -> void:
	_put_up()
	_left_behind(harlan)
	if (s.visit.get("freed", []) as Array).is_empty():
		_says(s.lead(), "goes", &"", true, harlan)
	go("sent")


## They'd got him out of his cell, or out of the door, with you there: they leave him to you. (One well off down the street
## is gone.)
func _left_behind(harlan: Node3D) -> void:
	for x: String in (s.visit.get("freed", []) as Array).duplicate():
		var id := StringName(x)
		if s.present(id) and harlan != null and (_inside(s.man(id).global_position) \
				or _flat(s.man(id).global_position, harlan.global_position) < _n("left_m", 10.0)):
			s._brain(id).leads = false
			s._brain(id)._surrender()
			s._brain(id).arrest(harlan)  # (his friends have left him to you: he comes along)
			(s.visit.freed as Array).erase(x)


func _inside(at: Vector3) -> bool:
	var b: Node3D = s.folk.halls.get("jail")
	if b == null or not is_instance_valid(b):
		return false
	var p := b.global_transform.affine_inverse() * at
	return p.x > 0.0 and p.x < 10.6 and p.z > 0.5 and p.z < 22.6


## He won't be told: his gun comes out, or, out already, it's turned on you. False when there's nothing for it but his hands.
func escalates(harlan: Node3D) -> bool:
	if harlan == null:
		return false
	if s.rough.gunned():
		_fire(harlan)
		return true
	var id := s.lead()
	if not _armed(id) or not dares("guns_at"):
		return false
	s.h.merge({"lean": "guns", "up": true, "guns_t": 0.0, "say_t": 0.0}, true)
	s.visit["drew"] = true
	s.visit.by = (s.visit.men as Array).duplicate()
	for o: StringName in s.here():
		if _armed(o) and s._role(o) != "green" and s.man(o).global_position.distance_to(harlan.global_position) < 14.0:
			_level(o, harlan)
	_says(id, "guns", &"", true, harlan)
	s.hp.trouble.tell_keys(s.h, harlan)
	s.hp.log.append(["friends_guns", String(id)])
	return true


func _armed(id: StringName) -> bool:
	var m := s.man(id)
	return m != null and m.held_gun != null and m.physiology.can_hold("r")


func _level(id: StringName, at: Node3D) -> void:
	var b := s._brain(id)
	b.agenda = [{"do": &"to", "at": s.man(id).global_position, "face": at.global_position + Vector3.UP * 1.3, "near": 1.5, "gun": true}]
	b._step_started = true
	b._route = [] as Array[Vector3]


## Their guns on you: they wait on you to get out of it, so long; then fire, or go, as they've the nerve.
func _guns_step(delta: float, p: Node3D) -> void:
	var h := s.h
	h.guns_t = float(h.guns_t) + delta
	for id: StringName in s.here():
		var b := s._brain(id)
		if p != null and not b.agenda.is_empty() and b.agenda[0].has("gun"):
			b.agenda[0].face = p.global_position + Vector3.UP * 1.3
	var clear := p == null or (p.global_position.distance_to(_nearest_to(p)) > _n("clear_m", 7.0) and not in_doorway(p))
	if clear:
		_says(h.a, "thats_it", &"", false, p)
		_put_up()
		_on_with_it()
		return
	s._say_in_turn(delta, func() -> void: _once("guns.%d", h.a, &"", p), 1.3)
	if float(h.guns_t) >= _n("guns_s", 20.0):
		s.hp.log.append(["friends_shoot_or_go", dares("fires_at")])
		if dares("fires_at"):
			_fire(p)
		else:
			give_up(p)


func _fire(p: Node3D) -> void:
	s._say(s.lead(), "strangers.guns.turns", &"", true, p)
	for o: StringName in s.here():
		if _armed(o) and (o == s.lead() or s._role(o) != "green"):
			s._brain(o).turn_on(p)
	s.hp.log.append(["strangers_turn", String(s.lead())])


func _put_up() -> void:
	if s.h.get("lean", "") == "guns":
		s.rough.put_up()
		s.h.lean = ""
		s.h.up = false


## Back to what they were at.
func _on_with_it() -> void:
	match String(s.h.phase):
		"in", "out":
			_leg_t = 0.0
		_:
			s.h.erase("kicker")
			for id: StringName in s.here():
				_to_front(id)
			_phase("door")


## "Wait there, I'll get him": they give you as long as it takes, once.
func fetch(p: Node3D) -> Dictionary:
	var h := s.h
	var id := s.lead()
	var out := {"line": "fetch_him", "to": String(id), "answer": "waits", "how": ""}
	h["fetching"] = true
	h.waits = _n("wait_s", 75.0)
	h.words = int(h.words) + 1
	s.visit["met"] = true
	Events.deed.emit(p, &"calm", s.man(id), p.global_position)
	_put_up()
	_says(id, "waits", &"", true, p)
	s.hp.log.append(["friends_wait"])
	for o: StringName in s.here():
		_to_front(o)
	h.erase("kicker")
	return out


func _waits_step(delta: float, p: Node3D) -> void:
	s.h.waits = float(s.h.waits) - delta
	if float(s.h.waits) > 0.0:
		return
	_says(s.h.a, "waited", &"", true, p)
	if dares("door_at"):
		_phase("door")
	else:
		go("called")


## T's lines here (TownTrouble.options), the best first.
func options() -> Array:
	var out: Array = ["he_stays"] if not s.rough.gunned() else ["easy", "he_stays"]
	if s.h.phase in ["come", "call", "door"] and not bool(s.h.get("fetching", false)) and _prisoner() != &"":
		out.append("fetch_him")
	return out


## The quick word's end (TownTrouble._end): he's given way to it.
func end(p: Node3D) -> void:
	s.visit.stops = int(s.visit.stops) + 1
	s.visit["met"] = true
	_put_up()
	if s.h.phase == "out":
		_left_behind(p)
	go("sent")


## TownLaw let one of theirs go: before they came, or to them.
func on_let_go(id: StringName) -> void:
	if not on() or not (s.visit.owed.whom as Array).has(String(id)):
		_let_him_go(id)
		return
	s.hp.log.append(["friends_handed", String(id)])
	(s.visit.get_or_add("freed", []) as Array).append(String(id))
	s.visit["handed"] = true
	if loose.has(id):
		s.men[id] = loose[id]
		loose.erase(id)
	if s.h.is_empty() or not still_in().is_empty():
		return
	s.hp._later.append([1.5, func() -> void:
		if on() and not s.h.is_empty():
			for x: String in s.visit.freed:
				_his_own_man(StringName(x))
			_says(s.lead(), "obliged", &"", true, s.hp._harlan_now())
			_put_up()
			go("handed")])


# --- The town, asleep ------------------------------------------------------------------------------------------------------------------

## The door going in, or a shot: those near enough to be woken by it are, and the readiest two come out to look.
func _wakes(by: String) -> void:
	if (s.visit.get("woke", []) as Array).has(by):
		return
	(s.visit.get_or_add("woke", []) as Array).append(by)
	var at := door_at()
	var most := _n("hears_%s_m" % by, 60.0)
	var ready: Array = []
	for pid: StringName in s.folk.news._town():
		if s.folk.state.get(pid) in [&"dead", &"act", &"called"] or s.folk.kept_out.has(pid):
			continue
		var p := s.folk._person(pid)
		var place := s.folk.roster._book_place(p)
		var m := s.folk.folk_man(pid)
		var from: Vector3 = m.global_position if m != null else (s.folk.places.at(place) if s.folk.places.has(place) else Vector3.INF)
		if from == Vector3.INF or from.distance_to(at) > most:
			continue
		if not (s.visit.heard as Array).has(String(pid)):
			(s.visit.heard as Array).append(String(pid))
		if s.hp.trouble.is_woman(pid) or (s.visit.out as Array).has(String(pid)) or pid == TownDrunk.ID:
			continue
		var x := ValleyFolk.dials_of(p)
		var w := 0.55 * float(x.nerve) + 0.45 * float(x.duty) + _n("town_noise", 0.15) * s.hp.rng.randf_range(-1.0, 1.0)
		if w >= _n("town_at", 0.62):
			ready.append([w, pid])
	ready.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	s.hp.log.append(["friends_wake", by, (s.visit.heard as Array).size(), ready.map(func(x: Array) -> String: return String(x[1]))])
	for x: Array in ready:
		if (s.visit.out as Array).size() >= int(_n("town_most", 2.0)):
			return
		_out_he_comes(x[1])


func _out_he_comes(pid: StringName) -> void:
	var m := s.folk.call_out(pid, true)
	var b := m.get_node_or_null(^"Brain") as CivilianBrain if m != null else null
	if b == null:
		return
	var i := (s.visit.out as Array).size()
	(s.visit.out as Array).append(String(pid))
	var dir := m.global_position - door_at()
	dir.y = 0.0
	var ab: Array = (_spots().get("town", [[-4.0, -8.0], [15.0, -8.0]]) as Array)[i % 2]
	b.go_to(_out_pt(ab), door_at() + Vector3.UP * 1.4)
	_says(pid, "town", &"", true)


## Heard in the town while you're elsewhere: whoever's by you says what it is.
func _runs_for_you() -> void:
	var p := s.hp._harlan_now()
	if s.visit.has("ran") or p == null or not TownBadge.worn() or p.global_position.distance_to(door_at()) < _n("told_from_m", 18.0):
		return
	var best: HumanBody = null
	for pid: StringName in s.folk.people:
		var m := s.folk.folk_man(pid)
		if m == null or not m.physiology.is_conscious() or not s.hp.is_free(pid) or m.global_position.distance_to(door_at()) > _n("kick_m", 45.0) * 1.6:
			continue
		if m.global_position.distance_to(p.global_position) < 10.0 and (best == null or m.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
			best = m
	if best != null and _says(best.person_id, "told", &"", true, p) != "":
		s.visit["ran"] = String(best.person_id)


## A shot of anyone's by the jail while they're at it (StrangersGuns._on_shot).
func shot(origin: Vector3) -> bool:
	if not on() or origin.distance_to(door_at()) > 45.0:
		return false
	_wakes("shot")
	return true


# --- It's over ---------------------------------------------------------------------------------------------------------------------------

## They go, for `why`: sent, called (and thought better of it), held_door, taken, fight, broken, broke (out with him), handed.
func go(why: String) -> void:
	_put_up()
	s.visit.phase = "going"
	s.visit["why"] = why
	var held := still_in()
	s.hp.running.erase(s.h)
	s.hp.log.append(["friends_go", why, held])
	if _doors() != null:
		for x: String in s.visit.men:
			_doors().keys.erase(x)  # (the ring's left where he dropped it)
	var got := not (s.visit.get("freed", []) as Array).is_empty()
	var verb := _verb(why, got)
	var n := (s.visit.men as Array).size()
	s.h = {}
	last = {"day": s.folk.town_day(), "n": n, "how": "got" if got else ("tried" if int(s.visit.get("burst", false)) > 0 or why != "called" else "called"), "whom": held, "talked": false}
	if verb != &"":
		_tell(verb, n, bool(s.visit.get("met", false)) and verb != &"strangers_broke")
	for id: StringName in s.here():
		_off_home(id)
	for x: String in s.visit.get("out", []):
		var pid := StringName(x)
		s.hp._later.append([_n("town_stays_s", 14.0), func() -> void: s.folk.call_over(pid)])


func _verb(why: String, got: bool) -> StringName:
	var met := bool(s.visit.get("met", false))
	if why == "fight" and bool(s.visit.get("by_harlan", false)):
		return &"strangers_jail_fight"
	if bool(s.visit.get("handed", false)):
		return &"strangers_handed"
	if got:
		return (&"strangers_took" if int(s.visit.stops) > 0 else &"strangers_let_take") if met else &"strangers_broke"
	if met:
		return &"strangers_held"
	return &"strangers_tried" if int(s.visit.get("kicked", 0)) > 0 or bool(s.visit.get("burst", false)) or why == "held_door" else &""


## Where they go: back the way they came.
func off_spot(id: StringName) -> Array:
	var i := maxi((s.visit.men as Array).find(String(id)), 0)
	var at: Vector3 = s.visit.from
	return [at + Vector3(1.2 * i, 0, 0), at + (at - door_at())]


func _off_home(id: StringName) -> void:
	var o := off_spot(id)
	if _inside(s.man(id).global_position):
		var b := s._brain(id)
		var way := _way()
		way.reverse()
		var here := s.man(id).global_position
		var from := 0
		for i in way.size():
			if _flat(way[i], here) < _flat(way[from], here):
				from = i
		var route: Array[Vector3] = []
		for x: Vector3 in way.slice(from):
			route.append(x)
		route.append(_out_pt((_spots().front as Array)[0]))
		b.agenda = [{"do": &"to", "at": o[0], "face": o[1], "near": 2.0}]
		b._step_started = true
		b._stuck = 0.0
		b._route = route
		return
	s._send(id, o[0], o[1], 2.0)


## The night told: by those who came out to it as they saw it, by those who heard it from their beds, and by the town in the morning.
func _tell(verb: StringName, n: int, harlan: bool) -> int:
	var news := s.folk.news
	if news == null:
		return 0
	var over := _men_words(n)
	var who := StringName(String(s.visit.men[0]))
	var saw: Array = (s.visit.get("out", []) as Array).map(func(x: String) -> HumanBody: return s.folk.folk_man(StringName(x))).filter(func(m: HumanBody) -> bool: return m != null)
	var bodies := s.men.values().filter(func(m: Variant) -> bool: return is_instance_valid(m))
	var r := news.happen(verb, null, null, door_at(), over, saw, bodies, s.hp._harlan_now() if harlan else null)
	r["who"] = who
	for pid: StringName in news.versions:
		var v := news.version_of(pid, int(r.id))
		if not v.is_empty():
			v.who = who
	_morning_has(r, s.visit.get("heard", []))
	s._dated(r)
	s.visit["rid"] = int(r.id)
	return int(r.id)


## Those who heard it, and if nobody did, whoever's nearest the jail and first past it in the morning, have it without a face to it.
func _morning_has(r: Dictionary, heard: Array) -> void:
	var some := heard.duplicate()
	if some.is_empty() and not s.folk.news.versions.keys().any(func(pid: StringName) -> bool: return not s.folk.news.version_of(pid, int(r.id)).is_empty()):
		var best := INF
		for pid: StringName in s.folk.news._town():
			var place := s.folk.roster._book_place(s.folk._person(pid))
			var d := s.folk.places.at(place).distance_to(door_at()) if s.folk.places != null and s.folk.places.has(place) else 1e6
			if d < best:
				best = d
				some = [String(pid)]
	for x: String in some:
		if s.folk.news.version_of(StringName(x), int(r.id)).is_empty():
			s.folk.news.happen_to(StringName(x), int(r.id), &"")


static func _men_words(n: int) -> String:
	return ["nobody", "one man", "two men", "three men"][clampi(n, 0, 3)]


## Shooting after they'd been sent off: it's told over (TownStrangers._told_over has the way of it).
func told_over(by_harlan: bool) -> void:
	var news := s.folk.news
	if news == null or not by_harlan:
		return
	var rid := int(s.visit.get("rid", 0))
	var r := news.record(rid)
	if r.is_empty():
		_tell(&"strangers_jail_fight", (s.visit.men as Array).size(), true)
		return
	r["happen"] = &"strangers_jail_fight"
	r["harlan"] = true
	for pid: StringName in news.versions:
		var v := news.version_of(pid, rid)
		if not v.is_empty():
			v["happen"] = &"strangers_jail_fight"
			v["harlan"] = true
	s.folk.badge.job.heard_otherwise(rid)


func _over(how: String) -> void:
	s.hp.log.append(["friends_over", how])
	last = {"day": s.folk.town_day(), "n": 2, "how": how, "whom": still_in(), "talked": false}
	owed = {}


## The night's gone by with nobody to stand in their way: the same men and the same minds. Their work's done on the jail itself.
func resolve() -> void:
	if on():
		if s.visit.phase != "in":
			return
		if not (s.visit.get("freed", []) as Array).is_empty():
			go("broke")  # (he was out of it already)
			return
		owed = s.visit.owed
	if owed.is_empty():
		return
	var ids := comers()
	var how := "nobody" if ids.is_empty() else ("got" if dares("door_at") else "called")
	var whom := still_in()
	s.hp.log.append(["friends_been", how, ids])
	if how == "got":
		_break_in()
		for x: String in whom:
			var m := s.folk.law.taken_out(key_of(StringName(x)))
			if m != null and is_instance_valid(m):
				m.queue_free()
	last = {"day": int(owed.day), "n": ids.size(), "how": how, "whom": [] if how == "got" else whom, "talked": false}
	if how == "got" and s.folk.news != null:
		var news := s.folk.news
		var r := news._new_record(&"rough", door_at())
		r.merge({"day": int(owed.day), "hour": fmod(float(owed.h) + 0.4, 24.0), "rough": true, "happen": &"strangers_broke", "over": _men_words(ids.size()),
				"harlan": false, "who": StringName(String(ids[0])), "whom": &""}, true)
		var heard: Array = news._town().filter(func(pid: StringName) -> bool:
			var place := s.folk.roster._book_place(s.folk._person(pid))
			return s.folk.places != null and s.folk.places.has(place) and s.folk.places.at(place).distance_to(door_at()) <= _n("hears_door_m", 60.0)) \
					.map(func(pid: StringName) -> String: return String(pid))
		_morning_has(r, heard)
		if int(owed.day) < s.folk.town_day():
			var had := news._town().filter(func(pid: StringName) -> bool: return not news.version_of(pid, int(r.id)).is_empty())
			for pid: StringName in news._town():
				if news.version_of(pid, int(r.id)).is_empty() and not had.is_empty():
					news._told(had[s.hp.rng.randi() % had.size()], pid, int(r.id))
		s._dated(r)
	owed = {}


## The jail as they'd leave it: the front door kicked off its lock, the gate and the cells stood open.
func _break_in() -> void:
	var doors := _doors()
	if doors == null:
		return
	var l := leaf()
	if l != null and not open_in_front():
		var out := _out_pt([5.5, -1.0])
		var dir := l.middle() - out
		dir.y = 0.0
		for i in 20:
			if l.kick != null and l.kick.burst:
				break
			doors.kicked(l, Vector3(l.middle().x, out.y + 0.95, l.middle().z), dir.normalized(), 686.0, out.y + 0.95, null)
	var gate := leaf(_pt([7.34, 0.61, 14.45]))
	for g: DoorLeaf in [gate] + still_in().map(func(x: String) -> DoorLeaf: return leaf(_cell_door(StringName(x)))):
		if g != null:
			g.lock = &"latch"
			doors.put(g, g.open_to if g.open_to > 1.0 else 88.0)


## The clock's jumped (TownStrangers.hours).
func hours(now: Array) -> void:
	if owed.is_empty():
		return
	if still_in().is_empty():
		owed = {}
	elif not TownStrangers._before(now, [owed.day, float(owed.h) + 0.01]):
		resolve()


## Hours till they'd wake you, lying in the jail itself; -1 when nobody's coming or you're not in it.
func wakes_in_h(at: Vector3) -> float:
	if owed.is_empty() or not _inside(at) or still_in().is_empty() or comers().is_empty() or int(owed.day) != s.folk.town_day():
		return -1.0
	return maxf(float(owed.h) + 0.005 - s.hp.night_hour(), 0.0)


# --- What he says from his cell --------------------------------------------------------------------------------------------------------------

## The man in the cell, with you by: that evening, that they'll be back (as he believes); next morning, how it went.
func _cell_talk(p: Node3D) -> void:
	if p == null or on() or s.folk.law == null or s.folk.law.kept.is_empty():
		return
	for k: String in s.folk.law.kept:
		var id := StringName(String(s.folk.law.kept[k].whom))
		var m := s.man(id)
		if m == null or not s.folk.law._cells.has(k) or m.global_position.distance_to(p.global_position) > _n("talk_m", 5.0):
			continue
		if not owed.is_empty() and not _boast.has(id):
			_boast[id] = true
			_says(id, "boast", &"", true, p)
		elif owed.is_empty() and (last.get("whom", []) as Array).has(String(id)) and not bool(last.get("talked", true)):
			last.talked = true
			_says(id, "after." + String(last.how), &"", true, p)


# --- Saved ----------------------------------------------------------------------------------------------------------------------------------------

## (Half done, it's saved as still to come; but a save's only made as you wake, and by then it's been: `hours`.)
func to_dict() -> Dictionary:
	return {"owed": (s.visit.owed if on() and s.visit.phase == "in" else owed).duplicate(true), "last": last.duplicate(true)}


func from_dict(x: Dictionary) -> void:
	owed = (x.get("owed", {}) as Dictionary).duplicate(true)
	last = (x.get("last", {}) as Dictionary).duplicate(true)
	_legs.clear()
	_boast.clear()
	for m: Variant in loose.values():
		if is_instance_valid(m):
			(m as Node).queue_free()
	loose.clear()
