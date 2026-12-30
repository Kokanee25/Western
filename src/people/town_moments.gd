class_name TownMoments
extends RefCounted
## What happened in front of the townsfolk, and whether anyone spoke to it (#2233).
##
## A moment is one thing that happened with people by who saw it: a man struck, laid out or come round, a gun
## out, a knock, an arrest, a debt asked for, a drink bought, the doctor at a man, the dead, you walking by.
## It's written down from what the game already tells (the Events bus, the law's, the happenings', the fetch's,
## the bar's and the card table's own logs), with who was there awake to see it. The first line said near it
## within its `WAIT` that could be about it (by the line's key: `ABOUT`) answers it; talk of other things
## (two men on the price of wool) is counted apart. One nobody answered is a silence.
##
## It says nothing itself: TownSilences may, to one still unanswered after a beat. The bridge's `lr_silences` prints it (docs/playtests/long-run/).
## Cheap: a signal's few comparisons, a look at who's near only as a moment begins, and two looks a second.

## How near a man must be to have seen it (m), and a line to be said about it.
const SEEN_M := 14.0
const SAID_M := 22.0
## How long a moment waits for its answer (s), by kind; the rest `WAIT_S`.
const WAIT_S := 7.0
const WAIT := {"street": 40.0, "knock": 14.0, "passed": 5.0, "met": 4.0, "shot": 9.0, "laid_out": 10.0}
## The same kind over the same man within this long (s) is the same moment (a jab, a jab, a haymaker).
const SAME_S := {"struck": 8.0, "shot": 12.0, "gun_aimed": 12.0, "gun_drawn": 5.0, "shoved": 4.0, "passed": 150.0, "met": 150.0, "drink": 1.0}
## What a line's key begins with for it to be about a moment of that family; "" is any key.
const ABOUT := {
	"blow": ["civ.", "react.", "fetch.", "manners.fists", "manners.barred", "happen.", "drunk.steady", "silence.", "outlaw."],
	"hurt": ["civ.", "react.", "fetch.", "manners.fists", "manners.barred", "happen.fight", "drunk.steady", "silence.", "doctor.", "undertaker", "body."],
	"gun": ["civ.", "react.", "manners.gun", "bar.gun", "happen.cowed", "drunk.put_it_up", "drunk.steady", "drunk.holster", "silence.", "outlaw."],
	"gun_away": ["civ.relief", "manners.gun", "react.back", "drunk.", "silence."],
	"knock": ["knock", "day.store_open", "day.shut", "day_one.", "silence.", "civ.damage"],
	"law": ["react.", "tank.", "drunk.jail", "drunk.lead", "drunk.let_go", "happen.theft", "silence.", "outlaw."],
	"quarrel": ["happen.", "react.", "silence.", "tank."],
	"drink": ["bar.", "manners.", "drunk.drink", "silence."],
	"cards": ["card.", "silence."],
	"you": [""],
}
## You on the street with somebody in earshot: a stretch this long (s) that no line's said in is a silence too.
const STREET_EVERY_S := 60.0
## A line of one of these is talk of its own, never an answer.
const OWN_TALK := ["heard.", "chat.", "bit.", "room.toast", "news."]
const KEEP := 600
## A man out cold is a moment again after this long lying there (s), and each so long after.
const STILL_S := 25.0
const STILL_AGAIN_S := 150.0

## {id, kind, sub, family, t (_ran), day, hour, who, whom, at, where, seers [ids], line, key, by, after (s), other
## (lines of other talk said by it meanwhile), done}.
var log: Array[Dictionary] = []
## Your last shot, seen or not: when (vf._ran) and where.
var fired_t := -INF
var fired_at := Vector3.INF
var vf: ValleyFolk
## Who speaks to one nobody has (TownSilences).
var silences: TownSilences
var _open: Array[Dictionary] = []
var _n := 0
var _look := 0.0
## How far each system's own log has been read.
var _read := {}
## Men seen out cold: the body -> {since, told (the next "still down" at)}.
var _out := {}
var _gun_since := -1.0
var _gun_told := false
var _in_room := false
var _passed := {}
var _street := 0.0
## A man -> who last struck or shot him [id, when]: whose doing it is that he's down.
var _hit_by := {}
## The last few lines said: [when, where, key, own talk, speaker, text]. A moment read off a system's log is up to
## half a second old by then, and its line may have come first.
var _lately: Array = []
const LATE_S := 0.8


func _init(folk: ValleyFolk = null) -> void:
	vf = folk


## Listen (ValleyFolk's _ready, once its systems are made).
func start() -> void:
	Events.deed.connect(_on_deed)
	Events.shot_fired.connect(_on_shot)
	Events.person_fell.connect(_on_fell)
	Events.person_died.connect(_on_died)
	Events.spoke.connect(_on_spoke)
	Events.overheard.connect(_on_overheard)
	vf.knocked.connect(_on_knocked)
	if vf.cards != null:
		vf.cards.you_did.connect(_on_cards)


## Stop (the folk going: the signals would keep it, and them, alive).
func stop() -> void:
	for x: Array in [[Events.deed, _on_deed], [Events.shot_fired, _on_shot], [Events.person_fell, _on_fell],
			[Events.person_died, _on_died], [Events.spoke, _on_spoke], [Events.overheard, _on_overheard]]:
		if (x[0] as Signal).is_connected(x[1]):
			(x[0] as Signal).disconnect(x[1])


# --- A moment -------------------------------------------------------------------------------------------

## Write down a moment, if anyone but its own two was there to see it (`need_seer` false: the two will do, a
## man spoken to at a door). `sub` tells kinds of one kind apart ("debt", "whiskey"). {} if nobody saw, or it's
## one already open or just gone.
func note(kind: String, family: String, who: String, whom: String, at: Vector3, sub := "", need_seer := true) -> Dictionary:
	var now := vf._ran
	for i in range(log.size() - 1, -1, -1):
		var m := log[i]
		if now - float(m.last) > 200.0 and now - float(m.t) > 200.0:
			break
		if m.kind == kind and m.whom == whom and m.sub == sub and now - float(m.last) <= float(SAME_S.get(kind, 2.0)):
			m.last = now
			return {}
	var seers := seen_by(at, [who, whom])
	if need_seer and seers.is_empty():
		return {}
	_n += 1
	var out := {"id": _n, "kind": kind, "sub": sub, "family": family, "t": now, "last": now, "day": vf.town_day(),
			"hour": snappedf(vf.hour(), 0.01), "who": who, "whom": whom, "at": at, "where": where(at), "seers": seers,
			"line": "", "key": "", "by": "", "after": -1.0, "other": 0, "done": false}
	log.append(out)
	if log.size() > KEEP:
		log.pop_front()
	_open.append(out)
	for l: Array in _lately:
		if now - float(l[0]) <= LATE_S:
			_hears(out, l)
	return out


## Who was by, awake, and could have seen it (nearest first), the ones it's about left out.
func seen_by(at: Vector3, but: Array) -> Array:
	var found: Array = []
	for id: StringName in vf.people:
		if String(id) in but:
			continue
		var man := vf.folk_man(id)
		if man == null or not man.is_inside_tree() or not man.physiology.is_conscious():
			continue
		var d := man.global_position.distance_to(at)
		if d > SEEN_M or absf(man.global_position.y - at.y) > 2.5 or (d > 4.0 and _indoors(man.global_position) != _indoors(at)):
			continue
		found.append([d, String(id)])
	found.sort()
	return found.map(func(x: Array) -> String: return x[1])


func _indoors(at: Vector3) -> bool:
	return vf.room != null and vf.room.inside(at, 0.3)


func where(at: Vector3) -> String:
	if _indoors(at):
		return "the saloon"
	return vf.fetch.place_name(at) if vf.fetch != null else "the street"


## An id for a body: a townsman's, `harlan`, or its name.
static func id_of(n: Variant) -> String:
	if not is_instance_valid(n) or not n is Node:
		return ""
	return String(TownNews.HARLAN) if n is Player else Speech._id_of(n as Node)


# --- The answers ----------------------------------------------------------------------------------------

func _on_overheard(speaker: Node, text: String, _info: Dictionary) -> void:
	_on_spoke(speaker, text)


func _on_spoke(speaker: Node, text: String) -> void:
	if not speaker is Node3D or speaker is Player:
		return
	var key := Speech.passing_key
	var l := [vf._ran, Speech.at_of(speaker), key, _begins(key, OWN_TALK), id_of(speaker), text]
	_lately.append(l)
	if _lately.size() > 4:
		_lately.pop_front()
	for m: Dictionary in _open:
		_hears(m, l)


## The line `l` said near the moment `m`: its answer, or talk of something else.
func _hears(m: Dictionary, l: Array) -> void:
	if m.line != "" or (l[1] as Vector3).distance_to(m.at) > SAID_M:
		return
	if l[3] or not _begins(String(l[2]), ABOUT.get(m.family, [""])):
		m.other = int(m.other) + 1
		return
	m.line = l[5]
	m.key = l[2]
	m.by = l[4]
	m.after = snappedf(vf._ran - float(m.t), 0.1)


static func _begins(key: String, list: Array) -> bool:
	for k: String in list:
		if key.begins_with(k):
			return true
	return false


# --- What happens ---------------------------------------------------------------------------------------

func _on_deed(actor: Node, kind: StringName, target: Node, at: Vector3) -> void:
	if not actor is Player and not actor is HumanBody:
		return
	var who := id_of(actor)
	var whom := id_of(target)
	match kind:
		&"hit_fist", &"kick", &"kick_down":
			if target is HumanBody:
				_hit_by[whom] = [who, vf._ran]
				note("struck", "blow", who, whom, at, "you" if actor is Player else "them", false)
		&"shove":
			if target is HumanBody:
				note("shoved", "blow", who, whom, at, "you" if actor is Player else "them", false)
		&"draw":
			if actor is Player:
				note("gun_drawn", "gun", who, "", at)
		&"aim_at":
			if actor is Player and target is HumanBody:
				note("gun_aimed", "gun", who, whom, at, "", false)
		&"hit":
			_hit_by[whom] = [who, vf._ran]
		&"holster":
			if actor is Player:
				note("gun_put_up", "gun_away", who, "", at)


func _on_shot(origin: Vector3, _dir: Vector3, shooter: Node) -> void:
	if shooter is Player:
		fired_t = vf._ran
		fired_at = origin
	note("shot", "gun", id_of(shooter), "", origin, "you" if shooter is Player else "them")


func _on_fell(person: Node, _conscious: bool) -> void:
	var man := person as HumanBody
	if man == null or man.person_id == &"":
		return
	if man.physiology.alive and not man.physiology.is_conscious():
		_laid_out(man)


func _laid_out(man: HumanBody) -> void:
	if _out.has(man):
		return
	_out[man] = {"since": vf._ran, "told": vf._ran + STILL_S}
	note("laid_out", "hurt", did_it(id_of(man), 20.0), id_of(man), ValleyFolk._body_at(man))


## Who put him there, if anyone did in the last `within` s ("" else).
func did_it(whom: String, within := INF) -> String:
	var h: Variant = _hit_by.get(whom)
	return String(h[0]) if h != null and vf._ran - float(h[1]) <= within else ""


func _on_died(person: Node, _cause: StringName) -> void:
	var man := person as HumanBody
	if man != null and man.is_inside_tree() and man.person_id != &"":
		_out.erase(man)
		note("died", "hurt", "", id_of(man), ValleyFolk._body_at(man))


func _on_knocked(place: StringName, inside: Array, by: Node, at: Vector3) -> void:
	if not by is Player:
		return
	var sub := "nobody in" if inside.is_empty() else ("open" if vf.shop_open(place) else "shut, somebody in")
	var m := note("knock", "knock", id_of(by), String(place), at, sub, false)
	if not m.is_empty():
		m.where = String(place)
		m.seers = inside.map(func(i: Variant) -> String: return String(i)) + (m.seers as Array)


func _on_cards(verb: StringName, info: Dictionary) -> void:
	var men: Array = info.get("men", [])
	if verb in [&"call", &"fold", &"raise"] or men.is_empty() or not is_instance_valid(men[0]):
		return  # (the table's own talk goes with the play)
	note("cards", "cards", String(TownNews.HARLAN), "", (men[0] as Node3D).global_position, String(verb), false)


# --- Looked at twice a second ---------------------------------------------------------------------------

func step(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	var now := vf._ran
	for m: Dictionary in _open:
		if now - float(m.t) > float(WAIT.get(m.kind, WAIT_S)):
			m.done = true
	_open = _open.filter(func(m: Dictionary) -> bool: return not m.done)
	_men_out(now)
	_logs()
	if silences != null:
		silences.step(_open)
	var p := vf.get_tree().get_first_node_in_group(&"player") as Player if vf.is_inside_tree() else null
	if p != null:
		_you(p, now)


## The men lying out cold: come round, or still there `STILL_S` on (and again each `STILL_AGAIN_S`).
func _men_out(now: float) -> void:
	for id: StringName in vf.people:
		var b := vf.people[id] as HumanBody if is_instance_valid(vf.people[id]) else null
		if b != null and b.is_inside_tree() and b.limp and b.physiology.alive and not b.physiology.is_conscious():
			_laid_out(b)
	for b: Variant in _out.keys():
		if not is_instance_valid(b) or not (b as HumanBody).is_inside_tree() or not (b as HumanBody).physiology.alive:
			_out.erase(b)
			continue
		var man := b as HumanBody
		if man.physiology.is_conscious():
			_out.erase(b)
			note("come_round", "hurt", did_it(id_of(man)), id_of(man), ValleyFolk._body_at(man), "", false)
		elif now >= float(_out[b].told):
			_out[b].told = now + STILL_AGAIN_S
			note("still_down", "hurt", did_it(id_of(man)), id_of(man), ValleyFolk._body_at(man))


func _you(p: Player, now: float) -> void:
	var at := p.global_position
	# Your gun out and kept out with people by.
	if p.drink != null and p.drink.gun_out():
		if _gun_since < 0.0:
			_gun_since = now
			_gun_told = false
		elif not _gun_told and now - _gun_since > 20.0:
			_gun_told = true
			note("gun_kept_out", "gun", String(TownNews.HARLAN), "", at)
	else:
		_gun_since = -1.0
	# In at the saloon's door, and out.
	var inside := vf.room != null and vf.room.inside(at)
	if inside != _in_room:
		_in_room = inside
		var barred := vf.manners != null and vf.manners.barred()
		if inside:
			note("came_in", "you", String(TownNews.HARLAN), "", at, "barred" if barred else "")
		elif barred:
			note("put_out", "you", String(TownNews.HARLAN), "", at)
	if inside:
		return
	_street += 0.5
	if _street >= STREET_EVERY_S:
		_street = 0.0
		note("street", "you", String(TownNews.HARLAN), "", at, part_of(vf.hour(), vf.town_day()))
	# A man passed close by out of doors: which part of the day it was.
	for id: StringName in vf.people:
		var man := vf.folk_man(id)
		if man == null or not man.physiology.is_conscious() or _indoors(man.global_position):
			continue
		# (On his way somewhere is a kind of its own, `met`: the town's `pass` talk is only from a man who's got there.)
		var going: bool = vf.state.get(id) == &"going"
		if not going and vf.state.get(id) != &"in":
			continue
		var d := man.global_position.distance_to(at)
		if d > 9.0:
			_passed.erase(id)
		elif d < 4.0 and not _passed.has(id):
			_passed[id] = true
			note("met" if going else "passed", "you", String(TownNews.HARLAN), String(id), man.global_position, part_of(vf.hour(), vf.town_day()), false)


## The part of the day a man's passed in: Sunday's its own.
static func part_of(h: float, day: int) -> String:
	if h >= 5.0 and h < 12.0:
		return "Sunday morning" if Calendar.weekday_name(day) == "Sunday" else "morning"
	return "afternoon" if h >= 12.0 and h < 18.0 else ("dusk" if h >= 18.0 and h < 21.0 else "night")


## What's new in `rows` since it was last read under `name`.
func _new(name: String, rows: Array) -> Array:
	var from := int(_read.get(name, rows.size() if not _read.has(name) and rows.size() > 40 else 0))
	_read[name] = rows.size()
	return rows.slice(mini(from, rows.size()))


func _at_man(id: String) -> Vector3:
	var man := vf.folk_man(StringName(id))
	return ValleyFolk._body_at(man) if man != null and man.is_inside_tree() else Vector3.INF


func _note_at_man(kind: String, family: String, who: String, whom: String, sub := "", need := true) -> void:
	var at := _at_man(who)
	if at == Vector3.INF:
		at = _at_man(whom)
	if at != Vector3.INF:
		note(kind, family, who, whom, at, sub, need)


func _logs() -> void:
	if vf.law != null:
		for e: Array in _new("law", vf.law.log):
			if String(e[0]) in ["arrest", "jailed", "let_go", "jailed_drunk", "looked_away", "sober"]:
				var at := _at_man(String(e[1]))
				if at == Vector3.INF:
					at = vf.law.jail_door()
				note(String(e[0]), "law", String(TownNews.HARLAN), String(e[1]), at)
	if vf.happen != null:
		for e: Array in _new("happen", vf.happen.log):
			_happened(e)
		if vf.happen.money != null:
			for e: Array in _new("money", vf.happen.money.log):
				if String(e[0]) == "paid":
					_note_at_man("wages", "quarrel", String(e[1]), "")
	if vf.service != null:
		for e: Dictionary in _new("bar", vf.service.log):
			if e.has("ok") and bool(e.ok) or String(e.get("why", "")) in ["gun", "barred", "drunk", "money"]:
				_note_at_man("drink", "drink", "barkeep", "", String(e.kind) if e.ok else "refused, " + String(e.why), false)
	if vf.fetch != null:
		for e: Array in _new("fetch", vf.fetch.trail):
			var what := String(e[1])
			if what in ["runs", "told doctor", "doctor leaves", "doctor tends", "doctor takes him in", "doctor done"]:
				var c := vf.fetch.calls.filter(func(x: Dictionary) -> bool: return is_instance_valid(x.down))
				_note_at_man("doctor", "hurt", String(e[2]), "", what)
				if not c.is_empty() and not log.is_empty() and log[-1].kind == "doctor" and log[-1].sub == what:
					log[-1]["down"] = c[-1].down
					log[-1].whom = id_of(c[-1].down)
	if vf.stages != null:
		for e: Array in _new("stages", vf.stages.log):
			if String(e[0]) in ["in", "burial", "grave"]:
				_note_at_man("the_dead", "hurt", "undertaker", String(e[1]), String(e[0]))


func _happened(e: Array) -> void:
	match String(e[0]):
		"dispute", "pester", "stay", "fight":
			_note_at_man("quarrel_begun", "quarrel", String(e[1]), String(e[2]), String(e[3]) if e.size() > 3 and e[0] == "dispute" else String(e[0]))
		"dispute_end", "pester_end", "stay_end", "fight_end":
			_note_at_man("quarrel_over", "quarrel", String(e[3]), String(e[4]), "%s, %s" % [String(e[0]).trim_suffix("_end"), e[1]])
		"asked":
			_note_at_man("asked_you", "quarrel", String(e[2]), "", String(e[1]))
		"took":
			_note_at_man("theft", "quarrel", String(e[1]), String(e[2]))
		"theft_end":
			_note_at_man("theft_over", "quarrel", String(e[2]), "", String(e[1]))
		"to_doctor":
			_note_at_man("beaten_goes", "quarrel", String(e[1]), "")


# --- The table ------------------------------------------------------------------------------------------

## Kind by kind, most often silent first: {kind, sub, seen, spoke, silent, talk (silent, but other talk by), keys}.
static func table_of(rows: Array) -> Array:
	var by := {}
	for m: Dictionary in rows:
		var k := "%s|%s" % [m.kind, m.sub]
		if not by.has(k):
			by[k] = {"kind": m.kind, "sub": m.sub, "seen": 0, "spoke": 0, "silent": 0, "talk": 0, "keys": {}}
		var r: Dictionary = by[k]
		r.seen += 1
		if String(m.line) != "":
			r.spoke += 1
			r["keys"][m.key] = int(r["keys"].get(m.key, 0)) + 1
		else:
			r.silent += 1
			r.talk += 1 if int(m.other) > 0 else 0
	var out: Array = by.values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.silent > b.silent if a.silent != b.silent else String(a.kind) + String(a.sub) < String(b.kind) + String(b.sub))
	return out


static func row_text(m: Dictionary) -> String:
	return "%s d%d %05.2f %s%s %s>%s %s [%s] %s" % ["SILENT" if m.line == "" else "spoke ", m.day, m.hour, m.kind,
			"" if m.sub == "" else " (%s)" % m.sub, m.who, m.whom, m.where, ",".join((m.seers as Array).slice(0, 4)),
			"other talk %d" % m.other if m.line == "" else "%s +%.1fs %s: %s" % [m.by, m.after, m.key, m.line]]
