class_name TownLastHour
extends RefCounted
## The saloon's last hour (#2238): what a bar room has after a quarter to eleven, by the people in it. TownHappenings
## owns it (`hp.last`) and plans it with the day; its numbers are data (config/valley_folk.json `happen.last`). Nothing
## here asks where Harlan is: it comes at its hour whether he's in the room or in his bed.
## - **Something late, every night** (`plan`): one of `late` (a man who won't go, a quarrel, a cut for a debt), in the
##   night's own order (seeded by the run and the day), at an hour of `late_h` the day's book can cast it, outside the
##   evening's count. If its men aren't there when the hour comes, the next of them is tried (TownHappenings._due_step).
## - **A cut for it** (kind `cut`): a man who owes no more than `cut.most` and the man he owes cut a pack, high card,
##   the debt doubled or gone (TownMoney.owed, so tomorrow's quarrel is over the new sum, or never comes). At the card
##   table between hands, else at the bar. The two cards are drawn from a real deck and lie face up while they're read.
## - **Closing**, every night (`close_step`): the barkeep calls the last of it at `call_h`, a drinker answers; `time_h`
##   he calls time and the men go by their own hours; after it the bar pours for nobody (`shut`, BarService), and a
##   deputy still stood there is told so.
## Hours past midnight run on from the evening (25.5 is half past one), as TownHappenings.night_hour gives them.

var hp: TownHappenings
var folk: ValleyFolk
var d: Dictionary
## The cut on the table: {a (owes), b (owed), sum, ca, cb (cards), phase, t}. {} when there's none.
var now := {}
## Closing's own: the town day it's for, and which of its beats are done.
var _day := -1
var _done := {}
var _answer_t := -1.0
var _cards: MultiMeshInstance3D


func _init(h: TownHappenings, data: Dictionary) -> void:
	hp = h
	folk = h.folk
	d = data


func _n(from: Dictionary, k: String, dflt: float) -> float:
	return float(from.get(k, dflt))


func _cd() -> Dictionary:
	return d.get("cut", {})


# --- Planned with the day ----------------------------------------------------------------------------------

## The night's late one, added to `due` ([kind, the hour, the kinds to try after it]).
func plan(day: int, due: Array) -> void:
	if d.is_empty():
		return
	var rng := RandomNumberGenerator.new()  # (its own: the evening's draws stay as they were)
	rng.seed = hash([folk.run_seed, day, "last"])
	var span: Array = d.get("late_h", [22.75, 24.5])
	var kinds: Array = (d.get("late", ["stay", "dispute", "cut"]) as Array).duplicate()
	for i in range(kinds.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var k: String = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = k
	if due.any(func(x: Dictionary) -> bool: return x.kind == "stay"):
		kinds.erase("stay")  # (one man a night who won't go)
	for i in kinds.size():
		var fits: Array = []
		var h := float(span[0])
		while h <= float(span[1]):
			if hp.book_cast(kinds[i], h) != "":
				fits.append(h)
			h += 0.25
		if fits.is_empty():
			hp.log.append(["plan_skip", "late " + String(kinds[i]), "no cast in the book"])
			continue
		var at: float = fits[rng.randi() % fits.size()]
		due.append({"kind": kinds[i], "h": at, "tries": 0, "book": hp.book_cast(kinds[i], at), "late": true,
				"until": float(span[1]) + 0.5, "then": kinds.slice(i + 1) + kinds.slice(0, i)})
		break
	# The last game: a cut as the card table breaks up, the last call just made.
	var ch: Array = _cd().get("h", [25.6, 25.9])
	if rng.randf() < _n(_cd(), "odds", 0.6) and hp.book_cast("cut", float(ch[0])) != "":
		due.append({"kind": "cut", "h": float(ch[0]), "tries": 0, "book": hp.book_cast("cut", float(ch[0])), "late": true, "until": float(ch[1])})


# --- A cut for it ------------------------------------------------------------------------------------------

## Who'd cut for a debt, from who's at which spot ({id: [where, doing, person]}, the day's book): "a+b" or "".
func book_cast(at: Dictionary) -> String:
	for a: StringName in at:
		for b: StringName in at:
			if _would(a, b) and _together(at[a][0], at[a][1], at[b][0], at[b][1]):
				return "%s+%s" % [a, b]
	return ""


func _would(a: StringName, b: StringName) -> bool:
	var owes := hp.money.debt(a, b)
	return a != b and owes > 0 and owes <= int(_cd().get("most", 800)) and not hp.trouble.is_woman(a) and not hp.trouble.is_woman(b)


## In reach of one pack: both at the card table, or the one who owes at his drink by the other at the bar.
func _together(pa: Vector3, da: String, pb: Vector3, db: String) -> bool:
	if da == "play" and db == "play":
		return pa.distance_to(pb) <= _n(_cd(), "table_m", 2.6)
	return da == "drink" and db in ["drink", "counter"] and pa.distance_to(pb) <= _n(_cd(), "bar_m", 3.0)


## The two who'd do it now, from who's there ({} if none).
func cast() -> Dictionary:
	var ids: Array = folk.people.keys().filter(func(pid: StringName) -> bool: return hp.may_cast(pid))
	ids.sort()
	for a: StringName in ids:
		for b: StringName in ids:
			if _would(a, b) and _together(folk.folk_man(a).global_position, hp.doing(a), folk.folk_man(b).global_position, hp.doing(b)):
				return {"a": a, "b": b}
	return {}


func start_cut(c: Dictionary) -> bool:
	if not now.is_empty() or c.is_empty():
		return false
	var a := StringName(c.a)
	var b := StringName(c.b)
	if hp.doing(a) == "play" and folk.cards != null:
		if not folk.cards.state in [&"idle", &"between"]:
			return false  # (never over a hand being played: asked again in a moment)
		folk.cards._t = maxf(folk.cards._t, _n(_cd(), "say_s", 4.0) * 5.0)  # the next deal waits for it
	var deck: Array = range(52)
	var ca: int = deck.pop_at(hp.rng.randi() % deck.size())
	var cb: int = ca
	while Poker.rank(cb) == Poker.rank(ca):  # (a tie's cut again, before either is turned up)
		cb = deck[hp.rng.randi() % deck.size()]
	now = {"a": a, "b": b, "sum": hp.money.debt(a, b), "ca": ca, "cb": cb, "phase": 0, "t": 0.0}
	hp.log.append(["cut", String(a), String(b), int(now.sum)])
	if hp._say(a, "happen.cut.offer", b, {"sum": TownMoney.words(int(now.sum))}) == "":
		now = {}
		return false
	return true


func step(delta: float) -> void:
	_cut_step(delta)
	_close_step(delta)


func _cut_step(delta: float) -> void:
	if now.is_empty():
		return
	var a := StringName(now.a)
	var b := StringName(now.b)
	if not _still(a) or not _still(b):
		_cut_over("broken")
		return
	now.t = float(now.t) + delta
	if float(now.t) < _n(_cd(), "say_s", 4.0):
		return
	now.t = 0.0
	now.phase = int(now.phase) + 1
	match int(now.phase):
		1:
			hp._say(b, "happen.cut.take", a, {}, false)
			_show(0)
		2:
			_show(1)
			hp._say(a, "happen.cut.card", b, {"Card": card_words(int(now.ca))}, true)
		3:
			_show(2)
			var won := Poker.rank(int(now.ca)) > Poker.rank(int(now.cb))
			var sum := hp.money.cut(a, b, won)
			var slots := {"Card": card_words(int(now.cb)), "sum": TownMoney.words(sum)}
			hp._say(b, "happen.cut.square" if won else "happen.cut.double", a, slots)
			now["end"] = "square" if won else "double"
		5:
			_cut_over(String(now.end))


func _still(pid: StringName) -> bool:
	var m := folk.folk_man(pid)
	return m != null and m.physiology.is_conscious() and folk.state.get(pid) == &"in"


## Trouble in the room, a scene, or done: the cards gathered. A cut broken off before the cards were read leaves
## the debt as it was.
func _cut_over(how: String) -> void:
	if now.is_empty():
		return
	hp.history.append({"day": folk.town_day(), "h": snappedf(folk.hour(), 0.01), "kind": "cut", "end": how, "by": "",
			"who": String(now.a), "whom": String(now.b), "over": "a debt", "harlan": false})
	hp.log.append(["cut_end", how, String(now.a), String(now.b)])
	now = {}
	_show(0)
	if _cards != null and is_instance_valid(_cards):
		_cards.queue_free()
	_cards = null


## "A nine", "An eight": the card as he reads it out.
static func card_words(c: int) -> String:
	var name: String = Poker.RANK_WORDS[Poker.rank(c)]
	return ("An " if name in ["eight", "ace"] else "A ") + name


## The pack and the cards turned up so far, on the table or the bar between the two (nothing in the social lab's
## town, whose men have no bodies).
func _show(up: int) -> void:
	if now.is_empty() or not folk.is_inside_tree():
		return
	var at := _surface()
	if at == Vector3.INF:
		return
	if _cards == null or not is_instance_valid(_cards):
		_cards = MultiMeshInstance3D.new()
		_cards.name = "CutCards"
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = PlayingCards.card_mesh()
		_cards.multimesh = mm
		_cards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cards.visibility_range_end = 25.0
		folk.add_child(_cards)
		_cards.top_level = true
		_cards.global_transform = Transform3D()
		_cards.custom_aabb = AABB(at - Vector3.ONE * 0.5, Vector3.ONE)
	const PACK := 10
	var mm := _cards.multimesh
	mm.instance_count = PACK + up
	for k in PACK:
		mm.set_instance_transform(k, Transform3D(PlayingCards.FACE_DOWN, at + Vector3.UP * (0.001 + k * 0.0012)))
		mm.set_instance_custom_data(k, Color(float(PlayingCards.BACK), 0.0, 0.0, 0.0))
	for k in up:
		var man := folk.folk_man(StringName(now.a if k == 0 else now.b))
		var to := man.global_position - at
		to.y = 0.0
		mm.set_instance_transform(PACK + k, Transform3D(Basis(), at + to.normalized() * 0.13 + Vector3.UP * 0.001))
		mm.set_instance_custom_data(PACK + k, Color(float(now.ca if k == 0 else now.cb), 0.0, 0.0, 0.0))


## Where the pack lies: the card table's middle, or the bar's top before the man who owes.
func _surface() -> Vector3:
	var a := StringName(now.a)
	if hp.doing(a) == "play" and folk.cards != null and folk.cards.table != null:
		return folk.cards.centre()
	if folk.service != null and folk.service.serving():
		return folk.service.spot_before(folk.folk_man(a))
	return Vector3.INF


# --- Closing -----------------------------------------------------------------------------------------------

## Has he called time (till the house opens again)?
func shut() -> bool:
	return _done.has("time") and _day == folk.town_day()


## Is it closing, from the last call on (the lines' `happening`: "closing")?
func closing() -> bool:
	return _done.has("call") and _day == folk.town_day()


func _keeper() -> StringName:
	return StringName(String(d.get("keeper", "barkeep")))


func _close_step(delta: float) -> void:
	var day := folk.town_day()
	if day != _day:
		_day = day
		_done.clear()
		_answer_t = -1.0
	var c: Dictionary = d.get("closing", {})
	if c.is_empty() or (StoryState.has_fact("nolaw.murder") and not StoryState.has_fact("nolaw.morning")):
		return  # (the murder's night: he's shut the bar already, TownDirection's 3.7)
	var h := hp.night_hour()
	if h < _n(c, "call_h", 25.5) or h >= _n(c, "until_h", 27.0):
		return
	var keep := _keeper()
	if not _still(keep) or hp.doing(keep) != "counter" or not hp._free_to_start() or not now.is_empty():
		return
	if folk.room != null and folk.room.since_trouble < _n(hp.d, "quiet_s", 20.0):
		return
	if _answer_t >= 0.0:
		_answer_t -= delta
		if _answer_t < 0.0:
			_answers()
	var time_h := _n(c, "time_h", 25.95)
	if not _done.has("call") and h < time_h:
		_done["call"] = true  # (his word is that it's so: the line's `needs` ask it)
		var left := _drinkers()
		if left.is_empty() or hp._say(keep, "happen.last.call", left[0]) == "":
			hp.log.append(["last_call", "nobody to call it to"])
		else:
			_answer_t = _n(c, "answer_s", 3.5)
			hp.log.append(["last_call", left.size()])
	elif not _done.has("time") and h >= time_h:
		_done["call"] = true
		_done["time"] = true
		var left := _drinkers()
		if not left.is_empty():
			hp._say(keep, "happen.last.time", left[0])
		hp.log.append(["time_called", left.size()])
		hp.history.append({"day": day, "h": snappedf(folk.hour(), 0.01), "kind": "closing", "end": "shut", "by": "",
				"who": String(keep), "whom": "", "over": "the night", "harlan": false})
	elif _done.has("time") and not _done.has("you") and h >= _n(c, "you_h", 26.15):
		# The room's empty but for you.
		var p := hp._harlan_now()
		if p != null and folk.room != null and folk.room.inside(p.global_position, 0.0) and _gone():
			_done["you"] = true
			hp._say(keep, "happen.last.you", &"", {}, true, p)


## The men still at their drink or their cards in the room.
func _drinkers() -> Array[StringName]:
	var out: Array[StringName] = []
	for pid: StringName in folk.people:
		if pid != _keeper() and hp.may_cast(pid) and hp.doing(pid) in ["drink", "play"] and not folk._person(pid).has("plays"):
			var m := folk.folk_man(pid)
			if folk.room == null or folk.room.inside(m.global_position, 1.0):
				out.append(pid)
	out.sort()
	return out


## Is every man out of the room but the house's own (`staff`), those still walking to the door counted in it?
func _gone() -> bool:
	var staff: Array = d.get("staff", ["barkeep"])
	for pid: StringName in folk.people:
		var m := folk.folk_man(pid)
		if m != null and not String(pid) in staff and folk.room.inside(m.global_position, 1.0):
			return false
	return true


## One of them answers him.
func _answers() -> void:
	for pid: StringName in _drinkers():
		if hp._say(pid, "happen.last.answer", _keeper(), {}, false) != "":
			return


func stand_aside() -> void:
	_cut_over("broken")


func clear() -> void:
	_cut_over("broken")
	_day = -1
	_done.clear()
