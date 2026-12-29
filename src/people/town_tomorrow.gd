class_name TownTomorrow
extends RefCounted
## Tomorrow remembers tonight (#2256; docs/briefs/free-roam-depth.md, step 3): what Harlan did one day has somebody
## waiting on him a later one. Kept in the save, so the day planned again after a load has it still; the lines are the
## script's (docs/scripts/town.json, scene `tomorrow`), the numbers config/tomorrow.json. Three so far:
## - **The man you laid out** (`laid`): put on the floor by Harlan's fists or boots, he comes over with a friend the next
##   evening he and Harlan are both in the saloon (a `comeback` in TownHappenings' day plan) and says when it was. A nod
##   owns to it; T's word, a gun, hands on them, walking off, or nothing said each end it their own way. A timid or
##   frightened man's friend does the talking.
## - **The debt you stepped into** (`debts`): settled by a word, scared quiet, paid in part, an empty pocket, or left
##   alone when he was asked: next payday it's the debt that's asked for, and what he did is in the asking.
## - **The man in the cell** (`cells`): in the morning he's at his bars and calls for his breakfast. The hotel's landlady
##   gives a plate on the county (T at her, her door brings her out), T at him gives it him; let out, he says which it was.

const DATA := "res://config/tomorrow.json"
const CELL := "cell."

var hp: TownHappenings
var folk: ValleyFolk
var d: Dictionary
## Man -> {day, h (when he was last laid out), n (times), came (times he's come back), done}.
var laid := {}
## "debtor>creditor" -> {day, h, how (word, gun, part, broke, stood_by), cents (paid, of a part)}.
var debts := {}
## Kept townsmen stood in their cells: their key in TownLaw.kept -> {pid, called, fed, slot, let_go}.
var cells := {}
## Men who called for their breakfast and haven't had it: their key in TownLaw.kept -> who.
var asked := {}
## A plate in Harlan's hand for them.
var plate := false
## The landlady at her door: {t, said}, {} when she isn't called.
var door := {}
## Just struck by Harlan: man -> when (folk._ran).
var _done_at := {}  # (pid -> when he was done with Harlan, `come_over`)
var _struck := {}
var _look := 0.0


func _init(h: TownHappenings, data: Dictionary = {}) -> void:
	hp = h
	folk = h.folk
	d = data if not data.is_empty() else load_data()
	folk.knocked.connect(_on_knocked)


static func load_data() -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return v if v is Dictionary else {}


func _back() -> Dictionary:
	return d.get("comeback", {})


func _cell() -> Dictionary:
	return d.get("cell", {})


static func _n(from: Dictionary, k: String, dflt: float) -> float:
	return float(from.get(k, dflt))


## When `day` at hour `h` was, as it's said on `today`: "last night", "yesterday", "Friday night", "on Friday", "last Saturday".
func when_words(day: int, h: float, today: int) -> String:
	var n := today - day
	var night := h >= _n(d, "evening_h", 17.0) or h < 5.0
	if n <= 0:
		return "tonight" if night else "today"
	if n == 1:
		return "last night" if night else "yesterday"
	if n < 7:
		return ("%s night" if night else "on %s") % Calendar.weekday_name(day)
	return "last %s" % Calendar.weekday_name(day) if n == 7 else "a while back"


# --- Each step --------------------------------------------------------------------------------------------

## Each physics step, planned or running or not: once `look_s`, who's down, who's in the cell, who's at the door.
func step(delta: float, harlan: Node3D) -> void:
	_look -= delta
	if _look > 0.0:
		return
	var dt := _n(d, "look_s", 0.5) - _look
	_look = _n(d, "look_s", 0.5)
	if not _struck.is_empty():
		_down_step()
	if (folk.law == null or folk.law.kept.is_empty()) and cells.is_empty() and door.is_empty() and asked.is_empty():
		return
	var p := harlan if harlan != null else hp._player() as Node3D
	_cells_step(p)
	_door_step(dt, p)


## A deed of Harlan's (TownHappenings._on_deed).
func deed(kind: StringName, target: Node) -> void:
	if kind in [&"hit_fist", &"shove", &"kick", &"kick_down"] and target is HumanBody and (target as HumanBody).person_id != &"":
		_struck[(target as HumanBody).person_id] = folk._ran


## A scene, the story or the hours passing: nobody's walked over to you or stood at the door through it.
func stand_aside() -> void:
	_door_shut()
	plate = false


# --- The man you laid out ---------------------------------------------------------------------------------

func _down_step() -> void:
	for pid: StringName in _struck.keys():
		if folk._ran - float(_struck[pid]) > _n(_back(), "down_s", 4.0):
			_struck.erase(pid)
			continue
		var m := folk.folk_man(pid)
		if m != null and m.physiology.alive and (m.limp or not m.physiology.is_conscious()):
			_struck.erase(pid)
			put_down(pid)


## `pid` laid out by Harlan, now.
func put_down(pid: StringName) -> void:
	var p := folk._person(pid)
	if p.is_empty() or p.has("act") or pid == TownDrunk.ID or hp.trouble.is_woman(pid) or (folk.news != null and folk.news._is_story(pid)):
		return
	var e: Dictionary = laid.get(String(pid), {"n": 0, "came": 0})
	e.merge({"day": folk.town_day(), "h": snappedf(folk.hour(), 0.01), "n": int(e.n) + 1, "done": false}, true)
	laid[String(pid)] = e
	hp.log.append(["laid", String(pid), int(e.n)])


## He put Harlan down himself (TryBrawl): they're even, and he's nothing to come back for.
func even(pid: StringName) -> void:
	if laid.erase(String(pid)):
		hp.log.append(["laid_even", String(pid)])


## May he come back, on `day`: laid out before it and not so long ago, not come over it yet, nor too often?
func _owed(pid: String, day: int) -> bool:
	var e: Dictionary = laid[pid]
	return not bool(e.done) and int(e.day) < day and day - int(e.day) <= int(_n(_back(), "keep_days", 15.0)) \
			and int(e.came) < int(_n(_back(), "times", 2.0))


## Who'd stand by him: the men tied to him as a friend or family, who live by the town's day.
func friends_of(pid: StringName) -> Array:
	var out: Array = []
	for p: Dictionary in folk.data.get("people", []):
		var o := StringName(String(p.id))
		if o != pid and p.has("day") and not p.has("act") and hp.tie(pid, o) in ["friend", "family"] and not hp.trouble.is_woman(o) \
				and not (_back().get("not_friends", []) as Array).has(String(o)):
			out.append(o)
	return out


## Is he in the saloon at hour `h` by the book, at something he can get up from?
func _in_at(pid: StringName, h: float) -> bool:
	var p := folk._person(pid)
	var b := folk.block_now(p, fposmod(h, 24.0))
	if not b.has("at") or b.has("round") or not _can_leave(p, String(b.get("do", ""))) or folk.spot(b.at).is_empty():
		return false
	return folk.room == null or folk.room.inside(folk.spot_point(folk.spot(b.at))[0], 1.0)


## (A hand of cards can be left; the band's and the bar's work can't.)
static func _can_leave(p: Dictionary, doing: String) -> bool:
	return not doing in TownHappenings.BUSY or (doing == "play" and not p.has("plays"))


## The day's plan: each man with it still to say, at an hour the book has him in, with a friend there if there's one.
func plan(day: int, due: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([folk.run_seed, day, "tomorrow"])  # (its own: the day's other draws are as they were)
	var hs: Array = (hp.d.get("hours", {}) as Dictionary).get("comeback", [19.0, 23.0])
	var ids: Array = laid.keys()
	ids.sort()
	for id: String in ids:
		if not _owed(id, day):
			continue
		var with: Array = []
		var alone: Array = []
		var h := float(hs[0])
		while h <= float(hs[1]):
			if _in_at(StringName(id), h):
				alone.append(h)
				if friends_of(StringName(id)).any(func(o: StringName) -> bool: return _in_at(o, h)):
					with.append(h)
			h += 0.25
		var fits := with if not with.is_empty() else alone
		if fits.is_empty():
			hp.log.append(["plan_skip", "comeback", id])
			continue
		due.append({"kind": "comeback", "h": float(fits[rng.randi() % fits.size()]) + rng.randf() * 0.2, "tries": 0, "book": id, "with": [id]})


## Start it: he's free, Harlan's in the room on his feet and not at cards. His friend, if he's in; else sent for.
func start_back(pid: StringName) -> bool:
	var p := hp._harlan_now()
	if not laid.has(String(pid)) or not _owed(String(pid), folk.town_day()) or not _may_come(pid) or not _here(p):
		return false
	var m := folk.folk_man(pid)
	if folk.room != null and not folk.room.inside(m.global_position, 1.0):
		return false
	var b: StringName = &""
	var best := INF
	for o: StringName in friends_of(pid):
		if _may_come(o) and folk.folk_man(o).global_position.distance_to(m.global_position) < minf(best, 25.0):
			b = o
			best = folk.folk_man(o).global_position.distance_to(m.global_position)
	var phase := "come"
	if b == &"":
		b = _send_for(pid, m)
		phase = "fetch" if b != &"" else "come"
	var h := {"kind": "comeback", "a": pid, "b": b, "lead": pid, "phase": phase, "t": 0.0, "aim": 0.0, "at": m.global_position,
			"heat": 0.0, "words": 0, "stayed": false, "escalated": "", "gesture": HeadGesture.new(), "say": [], "wait": 0.0}
	hp.running.append(h)
	if phase == "come":
		_set_out(h)
	hp.log.append(["comeback", String(pid), String(b), phase])
	return true


## Free to come over, in the room, at something he can leave.
func _may_come(pid: StringName) -> bool:
	return hp.may_cast(pid) and _can_leave(folk._person(pid), hp.doing(pid)) \
			and TownNews._calm(folk.folk_man(pid).get_node_or_null(^"Brain") as CivilianBrain) \
			and (folk.manners == null or not folk.manners.acts.any(func(x: MannersAct) -> bool: return x.man == folk.folk_man(pid)))


## Is anybody over at Harlan about last night, or only just done.
func having_it_out() -> bool:
	return _done_at.values().any(func(t: float) -> bool: return t + _n(_back(), "done_s", 8.0) > folk._ran) \
			or hp.running.any(func(h: Dictionary) -> bool: return h.kind == "comeback")


## Is he, or his friend, over at Harlan about last night now, or only just done and still at his last words (he
## wanted his place at the bar in the same breath: #2256's play log).
func come_over(pid: StringName) -> bool:
	return float(_done_at.get(pid, -INF)) + _n(_back(), "done_s", 8.0) > folk._ran or hp.running.any(func(h: Dictionary) -> bool: return h.kind == "comeback" and (h.a == pid or h.b == pid))


## Is Harlan there to be come up to: in the room, up and about, his hands not on the cards?
func _here(p: Node3D) -> bool:
	if p == null or not is_instance_valid(p) or (folk.room != null and not folk.room.inside(p.global_position, 0.5)):
		return false
	var pl := p as Player
	return pl == null or pl.wounds == null or (pl.input_enabled and pl.wounds.physiology.is_conscious() and not pl.wounds._at_cards() \
			and not TownManners.floored(pl) and not (pl.sleep != null and pl.sleep.sleeping))


## No friend of his in tonight: one who's in town is sent for, from wherever the book has him.
func _send_for(pid: StringName, m: HumanBody) -> StringName:
	if folk.places == null:
		return &""
	for o: StringName in friends_of(pid):
		var b := folk.block_now(folk._person(o), folk.hour())
		if folk.state.get(o) != &"out" or not b.has("in") or String(b.get("do", "")) in ["sleep", "away"] or folk.kept_out.has(o):
			continue
		var man := folk.call_out(o)
		var brain := man.get_node_or_null(^"Brain") as CivilianBrain if man != null else null
		if brain == null:
			continue
		brain.chores = []
		brain.chore = null
		brain.go_to(m.global_position, m.global_position)
		return o
	return &""


func _set_out(h: Dictionary) -> void:
	h.phase = "come"
	h.t = 0.0
	h.aim = 0.0
	for pid: StringName in _pair(h):
		folk.state[pid] = &"called"
		var b := folk.folk_man(pid).get_node_or_null(^"Brain") as CivilianBrain
		if b != null:
			folk.roster._stand_up(b)  # (his chair keeps a sat man, #2248)
	h.lead = _talker(h)


func _pair(h: Dictionary) -> Array:
	return [h.a, h.b].filter(func(x: StringName) -> bool: return x != &"" and folk.folk_man(x) != null)


## Who does the talking: he does, unless he's afraid of Harlan or has no nerve for it and his friend's by him.
func _talker(h: Dictionary) -> StringName:
	if h.b == &"" or folk.folk_man(h.b) == null:
		return h.a
	var afraid := folk.regard != null and folk.regard.band(h.a) == &"afraid"
	return h.b if afraid or hp.trouble.nerve_of(h.a) < 0.4 else h.a


func back_step(h: Dictionary, delta: float, harlan: Node3D) -> void:
	h.t = float(h.t) + delta
	var ma := folk.folk_man(h.a)
	var men := _pair(h).map(func(x: StringName) -> HumanBody: return folk.folk_man(x))
	# Hands on either of them, and it's on (before he's looked at: a good blow has him down already).
	for x: Array in hp._deeds:
		if x[0] in [&"hit_fist", &"shove", &"kick", &"kick_down"] and men.has(x[1]) and h.phase != "fetch":
			_fight(h, harlan, StringName((x[1] as HumanBody).person_id))
			return
	if ma == null or not ma.physiology.is_conscious() or harlan == null or not is_instance_valid(harlan) or not _here(harlan) and h.phase in ["fetch", "come"]:
		_off(h, "broken")
		return
	if h.phase == "fetch":
		_fetch_step(h, ma)
		return
	if folk.state.get(h.a) != &"called":
		_off(h, "broken")
		return
	h.at = ma.global_position
	for x: Array in hp._deeds:
		if (x[0] == &"draw" and ma.global_position.distance_to(harlan.global_position) <= _n(_back(), "gun_m", 10.0)) or (x[0] == &"aim_at" and men.has(x[1])):
			end_back(h, "cowed", harlan)
			return
	var off := ma.global_position.distance_to(harlan.global_position)
	if h.phase == "come":
		_come_step(h, delta, harlan, off)
		return
	for m: HumanBody in men:
		m.face(harlan.global_position + Vector3.UP * 1.5)
	if off > _n(_back(), "walk_m", 6.0):
		end_back(h, "walked", harlan)
		return
	if harlan is Player:
		var pl := harlan as Player
		var g: StringName = (h.gesture as HeadGesture).feed(rad_to_deg(pl.rotation.y), pl.get_pitch_degrees(), delta)
		if g != &"" and h.phase == "wait" and men.any(func(m: HumanBody) -> bool: return TownLaw.faced(pl, m, 5.0, 40.0)):
			if g == &"nod":
				end_back(h, "made_up", harlan)
			else:
				_his_mind(h, harlan, 0.0)  # (no: and that's answer enough for a hot man)
			return
	h.wait = float(h.wait) - delta
	if h.phase == "talk":
		if float(h.wait) <= 0.0:
			_next_line(h, harlan)
		return
	h.heat = float(h.heat) + delta / _n(_back(), "wait_s", 16.0) * (0.5 if bool(h.stayed) else 1.0)
	if float(h.heat) >= 1.0:
		_his_mind(h, harlan, 1.0)


## His friend on his way in: by him, they go over; too long about it, he goes over by himself.
func _fetch_step(h: Dictionary, ma: HumanBody) -> void:
	var mb := folk.folk_man(h.b)
	var there := mb != null and mb.physiology.is_conscious() and mb.global_position.distance_to(ma.global_position) <= 3.5
	if not there and mb != null and folk.state.get(h.b) == &"called" and float(h.t) < _n(_back(), "fetch_s", 150.0):
		h.aim = float(h.aim) - 1.0 / 60.0
		if float(h.aim) <= 0.0:
			h.aim = 2.0
			(mb.get_node(^"Brain") as CivilianBrain).go_to(ma.global_position + (mb.global_position - ma.global_position).normalized() * 1.2, ma.global_position + Vector3.UP * 1.5)
		return
	if not there and h.b != &"":
		folk.call_over(h.b)
		h.b = &""
	_set_out(h)


## Up to Harlan, wherever he is now, one beside the other.
func _come_step(h: Dictionary, delta: float, harlan: Node3D, off: float) -> void:
	var late := float(h.t) > _n(_back(), "come_s", 45.0)
	var stop := _n(_back(), "stop_m", 1.5)
	var mb := folk.folk_man(h.b) if h.b != &"" else null
	var by := mb == null or mb.global_position.distance_to(harlan.global_position) <= stop + 1.8 or float(h.t) > 0.5 * _n(_back(), "come_s", 45.0)
	if (off <= stop + 0.6 and by) or (late and off <= 4.5):
		h.phase = "talk"
		h.say = _words(h)
		h.wait = 0.0
		return
	if late:
		_off(h, "never_got_there")
		return
	h.aim = float(h.aim) - delta
	if float(h.aim) > 0.0:
		return
	h.aim = 1.0
	var ma := folk.folk_man(h.a)
	var to := ma.global_position - harlan.global_position
	to.y = 0.0
	to = to.normalized() if to.length() > 0.05 else Vector3.FORWARD
	var side := to.cross(Vector3.UP) * _n(_back(), "beside_m", 1.0)
	var i := 0
	for pid: StringName in _pair(h):
		var b := folk.folk_man(pid).get_node_or_null(^"Brain") as CivilianBrain
		if b != null:
			b.go_to(harlan.global_position + to * stop * 0.9 + side * i, harlan.global_position + Vector3.UP * 1.5)
		i += 1


## What they've come to say, each [who, line].
func _words(h: Dictionary) -> Array:
	var two: bool = h.b != &"" and folk.folk_man(h.b) != null
	if h.lead == h.a:
		return [[h.a, "tomorrow.back"], [h.b, "tomorrow.back.friend"], [h.a, "tomorrow.back.asks"]] if two \
				else [[h.a, "tomorrow.back"], [h.a, "tomorrow.back.asks"]]
	return [[h.b, "tomorrow.back.for_him"], [h.b, "tomorrow.back.asks.for_him"]]


func _next_line(h: Dictionary, harlan: Node3D) -> void:
	if (h.say as Array).is_empty():
		h.phase = "wait"
		hp.trouble.tell_keys(h, harlan)
		return
	var l: Array = h.say[0]
	var m := folk.folk_man(l[0])
	if m != null and Speech.left_s(m) > 0.0:
		return  # (still on his last)
	(h.say as Array).pop_front()
	var e: Dictionary = laid.get(String(h.a), {})
	var text := hp._say(l[0], String(l[1]), h.a, {"when": when_words(int(e.get("day", 0)), float(e.get("h", 20.0)), folk.town_day())}, true, harlan)
	h.wait = (Speech.seconds_of(text) if text != "" else 0.0) + _n(_back(), "gap_s", 0.6)


## Nothing said to him, or no: he's at you, or he's said his piece and goes back to his drink, by his own mind.
func _his_mind(h: Dictionary, harlan: Node3D, heat: float) -> void:
	var x := hp.trouble.mind_of(h.lead, h)
	x.heat = heat
	var ans := TownTrouble.answer_of(x, &"order", false, hp.rng.randf(), hp.trouble._wd().get("mind", {}))
	if ans in ["escalates", "mouths_stays"]:
		hp._say(h.lead, "tomorrow.back.swings", &"", {}, true)
		_fight(h, harlan, h.lead)
	else:
		end_back(h, "let_drop", harlan)


## It's come to blows: `pid` at Harlan, and the other with him. (TownTrouble.escalate's too.)
func _fight(h: Dictionary, harlan: Node3D, pid: StringName) -> void:
	var other: StringName = h.b if pid == h.a else h.a
	end_back(h, "fight", harlan)
	var m := folk.folk_man(pid)
	if harlan == null or m == null:
		return
	if m.physiology.is_conscious() and not m.limp:
		hp.trouble._at_harlan(m, harlan, true)
	var o := folk.folk_man(other) if other != &"" else null
	if o == null or not o.physiology.is_conscious() or o.global_position.distance_to(harlan.global_position) > 4.0:
		return
	hp._later.append([1.2, func() -> void:
		if is_instance_valid(o) and is_instance_valid(harlan) and o.physiology.is_conscious() and not o.limp:
			hp.trouble._at_harlan(o, harlan, true)])


func end_back(h: Dictionary, how: String, harlan: Node3D, by := "") -> void:
	hp.running.erase(h)
	var pair := _pair(h)
	hp.trouble._release(pair)
	for pid: StringName in pair:
		_done_at[pid] = folk._ran
	var pl := hp._harlan_now() as Player
	if pl != null and pl.wounds != null and String(h.get("keys", "")) != "":
		pl.wounds.unsay(String(h.keys))  # (answered: how to answer comes down)
	var e: Dictionary = laid.get(String(h.a), {})
	if not e.is_empty():
		e.done = true
		e.came = int(e.came) + 1
	var deed_of: String = {"settled": "settled", "went": "settled", "cowed": "cowed"}.get(how, "")
	if deed_of != "":
		hp.trouble._regard(deed_of, h.at, harlan, pair.map(func(x: StringName) -> HumanBody: return folk.folk_man(x)))
	match how:
		"cowed":
			hp._say(h.lead, "happen.cowed")
		"made_up":
			hp._say(h.lead, "tomorrow.back.made_up", h.a, {}, true, harlan)
			if folk.regard != null:
				folk.regard.done_to(h.a, "made_it_up")
		"walked":
			hp._say(h.lead, "tomorrow.back.walked", h.a, {}, true, harlan)
		"let_drop":
			hp._say(h.lead, "tomorrow.back.let_drop", h.a, {}, true, harlan)
		"went":
			hp.trouble._go(StringName(String(h.get("went", h.a))))
	hp.trouble._ended(h, how, by, h.a, h.b, "laid out", harlan)


## It came to nothing (a scene, he went down, you left): his day has him again, and he's it still to say.
func _off(h: Dictionary, why: String) -> void:
	hp.running.erase(h)
	if h.phase == "fetch" and h.b != &"":
		folk.call_over(h.b)
	hp.trouble._release(_pair(h))
	hp.log.append(["comeback_off", why, String(h.a)])
	if why != "stood_aside":
		hp.due.append({"kind": "comeback", "h": hp.night_hour(), "tries": 0, "book": String(h.a), "with": [String(h.a)], "next": hp._t + 60.0})


# --- The debt you stepped into ------------------------------------------------------------------------------

## What Harlan did about what `ow` owes `to` (`how`), while there's still something owed.
func debt_note(ow: StringName, to: StringName, how: String, cents := 0) -> void:
	if ow == &"" or to == &"":
		return
	var k := TownMoney._key(ow, to)
	if hp.money.debt(ow, to) <= 0:
		debts.erase(k)
		return
	debts[k] = {"day": folk.town_day(), "h": snappedf(folk.hour(), 0.01), "how": how, "cents": cents}
	hp.log.append(["debt_note", k, how])


## The debt payday asks for first: one he stepped into, on an earlier day, still owed. `fits`: can it be asked today?
func debt_first(day: int, fits: Callable) -> String:
	var ks: Array = debts.keys()
	ks.sort()
	for k: String in ks:
		if int(debts[k].day) < day and hp.money.owed.has(k) and fits.call(StringName(k.get_slice(">", 0)), StringName(k.get_slice(">", 1))):
			return k
	return ""


## The dispute `h` over a debt he stepped into, asked again on a payday: how he puts it, and what he asks Harlan. Said
## once: what he does this time is the next one's.
func debt_opens(h: Dictionary) -> void:
	var ow := hp.money.debtor_of(StringName(h.a), StringName(h.b))
	if String(h.over) != "debt" or String(h.get("first", "")) != "" or ow == &"" or not Calendar.is_payday(folk.town_day()):
		return
	var to: StringName = h.b if ow == StringName(h.a) else h.a
	var k := TownMoney._key(ow, to)
	if not debts.has(k) or int(debts[k].day) >= folk.town_day() or StringName(h.a) != to:
		return
	var e: Dictionary = debts[k]
	debts.erase(k)
	var who := folk.news.name_of(TownNews.HARLAN) if folk.news != null else "the deputy"
	h["first"] = "tomorrow.debt." + String(e.how)
	h["ask"] = "tomorrow.debt.ask." + String(e.how)
	h["slots"] = {"when": when_words(int(e.day), float(e.h), folk.town_day()), "who": who, "Who": TownNews._cap(who),
			"sum": TownMoney.words(hp.money.debt(ow, to)), "over": TownMoney.words(int(e.cents))}
	hp.log.append(["debt_again", k, String(e.how)])


# --- The man in the cell --------------------------------------------------------------------------------------

func _morning() -> bool:
	var hs: Array = _cell().get("hours", [5.5, 11.0])
	return folk.hour() >= float(hs[0]) and folk.hour() < float(hs[1])


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Each look: a townsman on the jail's book is at his bars of a morning while Harlan's by the jail; off the book he's out.
func _cells_step(p: Node3D) -> void:
	var by := p != null and is_instance_valid(p) and _morning() and _flat(p.global_position, folk.law.jail_door()) <= _n(_cell(), "near_m", 20.0) and hp._free_to_start()
	for k: String in cells.keys():
		if not folk.law.kept.has(k):
			_out(k, p)
		elif not by:
			_back_on_book(k)
	for k: String in asked.keys():
		if not folk.law.kept.has(k) or not _morning():
			_unfed(asked[k])  # (let out by the hour, or the morning gone: he asked, and got nothing)
			asked.erase(k)
	if not by:
		return
	for k: String in folk.law.kept:
		var e: Dictionary = folk.law.kept[k]
		if not cells.has(k) and bool(e.get("folk", false)) and cells.size() < (_cell().get("cells", []) as Array).size():
			_stand_in(k, StringName(String(e.whom)))
	for k: String in cells:
		_calls(k, p)


## Stood in a cell nobody else is in.
func _stand_in(k: String, pid: StringName) -> void:
	var taken: Array = cells.values().map(func(x: Dictionary) -> int: return int(x.slot))
	var slot := 0
	while taken.has(slot):
		slot += 1
	var c: Dictionary = _cell().cells[slot]
	var at := folk.hall_point("jail", c.at)
	var p := folk._person(pid)
	if at == Vector3.INF or p.is_empty() or folk.gone_for_good.has(pid) or folk.state.get(pid) in [&"dead", &"act"]:
		return
	var m := folk.folk_man(pid)
	if m == null:
		m = folk.roster._bring(p, false)
	if m == null:
		return
	var b := m.get_node_or_null(^"Brain") as CivilianBrain
	var look := folk.hall_point("jail", c.look) + Vector3.UP * 1.5
	if b != null:
		folk.roster._stand_up(b)
		b.chores = []
		b.chore = null
		b.go_to(at, look)
	m.global_position = at
	m.face(look)
	m.set_meta(&"kept", true)  # (cast in nothing, and G there lets him go)
	m.set_meta(&"in_cell", true)  # (Speech: only what's said from a cell, speech.json `in_cell`)
	folk.state[pid] = &"called"
	cells[k] = {"pid": pid, "slot": slot, "let_go": false}
	hp.log.append(["in_cell", String(pid), slot])


func _back_on_book(k: String) -> void:
	var pid: StringName = cells[k].pid
	cells.erase(k)
	var m := folk.folk_man(pid)
	if m == null:
		return
	m.remove_meta(&"kept")
	m.remove_meta(&"in_cell")
	folk.state[pid] = &"in"
	folk._going_to[pid] = [&"jail", &"sit"]
	folk._gone(pid)


## Kept no longer: out at the jail's door (as TownLaw puts any man out), with a word for how he was used.
func _out(k: String, p: Node3D) -> void:
	var c: Dictionary = cells[k]
	cells.erase(k)
	var m := folk.folk_man(c.pid)
	if m == null:
		return
	m.remove_meta(&"kept")
	m.remove_meta(&"in_cell")
	if not m.physiology.alive:
		return
	m.global_position = folk.law.jail_door()
	folk.call_over(c.pid)
	hp.log.append(["out_of_cell", String(c.pid), bool(c.get("fed", false))])
	if bool(c.let_go):
		return  # (he's said his word to that, TownHappenings.on_law)
	if p != null and _flat(p.global_position, m.global_position) <= _n(_cell(), "out_m", 12.0) and _can_hear(p as Player, m) and (c.has("fed") or c.has("called")):
		hp._say(c.pid, "tomorrow.cell.out.fed" if c.has("fed") else "tomorrow.cell.out.unfed", &"", {}, true, p)


func _unfed(pid: StringName) -> void:
	if folk.regard != null:
		folk.regard.done_to(pid, "not_fed_him")
	hp.history.append({"day": folk.town_day(), "h": snappedf(folk.hour(), 0.01), "kind": "cell", "end": "not_fed", "by": "",
			"who": String(pid), "whom": "", "over": "his breakfast", "harlan": true})
	hp.log.append(["cell_end", "not_fed", String(pid)])


## Once a morning, with the deputy in hearing, he calls for his breakfast by what he's in for.
func _calls(k: String, p: Node3D) -> void:
	var c: Dictionary = cells[k]
	var e: Dictionary = folk.law.kept[k]
	var today := folk.town_day()
	if int(e.get("called", -1)) == today:
		c["called"] = true
	if int(e.get("fed", -1)) == today:
		c["fed"] = true
	var m := folk.folk_man(c.pid)
	if c.has("called") or m == null or not m.physiology.is_conscious() or not hp.trouble._deputy_by(p, m.global_position, _n(_cell(), "call_m", 8.0)) \
			or not _can_hear(p as Player, m):
		return
	if hp._say(c.pid, "tomorrow.cell.calls." + _why(e), &"", {}, true, p) == "":
		return
	e["called"] = today
	c["called"] = true
	asked[k] = c.pid
	hp.log.append(["asked", "cell", String(c.pid)])
	var pl := p as Player
	if pl != null and pl.wounds != null and not plate:
		pl.wounds.say(cell_keys(), Cues.read_s(cell_keys()), false, true)


## Would Harlan hear him, and read it: awake, nothing held on the screen, no wall between (he slept in the jail's own
## bed, the man called at six through the wall, and only the hint came up: #2256's play log).
static func _can_hear(p: Player, m: HumanBody) -> bool:
	if p == null or p.wounds == null:
		return true
	if (p.sleep != null and p.sleep.sleeping) or not p.input_enabled or p.wounds.held_s() > 0.0:
		return false
	var ear := p.camera.global_position if p.camera != null else p.global_position + Vector3.UP * 1.6
	return not Overheard.walled(p, ear, m.global_position + Vector3.UP * 1.6)


static func _why(e: Dictionary) -> String:
	var w := String(e.get("why", ""))
	return w if w in ["drunk", "theft", "fight"] else "man"


## Men who've asked this morning and had nothing.
func unfed() -> Array:
	if folk.law == null:
		return []
	return folk.law.kept.keys().filter(func(k: String) -> bool:
		var e: Dictionary = folk.law.kept[k]
		return int(e.get("called", -1)) == folk.town_day() and int(e.get("fed", -1)) != folk.town_day())


## TownLaw let him go by Harlan's hand (G at his cell).
func on_law(verb: StringName, pid: StringName) -> void:
	for k: String in cells:
		if cells[k].pid == pid and verb == &"let_go":
			cells[k].let_go = true
			asked.erase(k)  # (out in time to buy his own)


# --- His plate --------------------------------------------------------------------------------------------------

func _cook() -> StringName:
	return StringName(String(_cell().get("cook", "landlady")))


## Harlan at the hotel's door with a man unfed: she comes to it.
func _door_step(delta: float, p: Node3D) -> void:
	var id := _cook()
	if not door.is_empty():
		var m := folk.folk_man(id)
		door.t = float(door.t) + delta
		if m == null or p == null or folk.state.get(id) != &"called" or float(door.t) > _n(_cell(), "door_s", 45.0) or not m.physiology.is_conscious() \
				or _flat(m.global_position, p.global_position) > 10.0 or (plate and float(door.t) > float(door.get("until", 0.0))):
			_door_shut()
		elif not bool(door.said) and _flat(m.global_position, p.global_position) <= _n(_cell(), "door_stop_m", 1.6) + 1.2:
			door.said = true
			m.face(p.global_position + Vector3.UP * 1.5)
			hp._say(id, "tomorrow.cell.door", &"", {}, false, p)
		return
	if not _wanted_at_door(p):
		return
	var place := StringName(String(_cell().get("hotel", "hotel")))
	if _flat(p.global_position, folk.places.at(place)) <= _n(_cell(), "door_m", 3.5):
		_to_door(p)


func _wanted_at_door(p: Node3D) -> bool:
	var place := StringName(String(_cell().get("hotel", "hotel")))
	return door.is_empty() and p != null and not plate and _morning() and folk.places != null and folk.places.has(place) and not unfed().is_empty() \
			and TownBadge.worn() and hp._free_to_start() and folk.state.get(_cook()) == &"out" and folk.book.inside(place).has(_cook())


func _to_door(p: Node3D) -> void:
	var m := folk.call_out(_cook(), true)
	var b := m.get_node_or_null(^"Brain") as CivilianBrain if m != null else null
	if b == null:
		return
	b.chores = []
	b.chore = null
	# To her own threshold, not to where he stood when she set out (he walks on, and she was on his toes).
	var at := folk.places.at(StringName(String(_cell().get("hotel", "hotel"))))
	var to := m.global_position - at
	to.y = 0.0
	b.go_to(at + to.normalized() * _n(_cell(), "door_stop_m", 1.6), p.global_position + Vector3.UP * 1.5)
	door = {"t": 0.0, "said": false}
	hp.log.append(["at_door", String(_cook())])


func _door_shut() -> void:
	if door.is_empty():
		return
	door = {}
	folk.call_over(_cook())


## A bang on her door is hers to answer, with a man unfed.
func _on_knocked(place: StringName, _inside: Array, by: Node, _at: Vector3) -> void:
	if place == StringName(String(_cell().get("hotel", "hotel"))) and by is Player and _wanted_at_door(by as Node3D):
		folk.claim_knock()
		_to_door(by as Node3D)


# --- T: Harlan's words (TownReplies says them) --------------------------------------------------------------------

## The replies of his that stand now.
func replies(p: Node3D, strict := false) -> Array:
	if folk.law == null or folk.law.kept.is_empty() or not TownBadge.worn():
		return []
	return ["cell.ask", "cell.feed"].filter(func(id: String) -> bool: return not reply_now(id, p, strict).is_empty())


## As TownReplies.open_now: whose it is, {} when it isn't open.
func reply_now(id: String, p: Node3D, strict := false) -> Dictionary:
	if not TownBadge.worn() or not _morning() or plate != (id == "cell.feed") or unfed().is_empty():
		return {}
	var up := hp.replies.held(id) and not strict
	var near := _n(_cell(), "reply_m", 3.5) + (1.0 if up else 0.0)
	var pids: Array = [_cook()] if id == "cell.ask" else unfed().filter(func(k: String) -> bool: return cells.has(k)).map(func(k: String) -> StringName: return cells[k].pid)
	for pid: StringName in pids:
		var m := folk.folk_man(pid)
		if m == null or not m.physiology.is_conscious() or m.global_position.distance_to(p.global_position) > near or not folk.state.get(pid) in [&"in", &"called"]:
			continue
		if up or hp.replies._faced(p, m):
			return {"man": m, "pid": pid, "slots": {}, "needs": {"to": {"alive": true, "awake": true, "within": near + 0.5}, "fact": {"nolaw.deputy": true}}}
	return {}


## What a man at his bars wants, on the screen: one of them, or all.
func cell_keys() -> String:
	return String(_cell().keys_many if folk.law != null and folk.law.kept.size() > 1 else _cell().keys)


func reply_text(id: String) -> String:
	var r: Dictionary = (d.get("replies", {}) as Dictionary).get(id, {})
	return String(r.get("many", r.get("text", ""))) if unfed().size() > 1 else String(r.get("text", ""))


## Said: her plate, or his breakfast.
func replied(id: String, m: HumanBody, p: Node3D) -> void:
	if id == "cell.ask":
		plate = true
		var text := hp._say(m.person_id, "tomorrow.cell.plate", &"", {}, true, p)
		if not door.is_empty():
			door["until"] = float(door.t) + Speech.seconds_of(text) + 2.0
		return
	for k: String in cells:
		if cells[k].pid != m.person_id:
			continue
		var e: Dictionary = folk.law.kept[k]
		e["fed"] = folk.town_day()
		cells[k]["fed"] = true
		asked.erase(k)
		hp._say(m.person_id, "tomorrow.cell.fed." + _why(e), &"", {}, true, p)
		if folk.regard != null:
			folk.regard.done_to(m.person_id, "fed_him")
		hp.history.append({"day": folk.town_day(), "h": snappedf(folk.hour(), 0.01), "kind": "cell", "end": "fed", "by": "reply",
				"who": String(m.person_id), "whom": "", "over": "his breakfast", "harlan": true})
		hp.log.append(["cell_end", "fed", String(m.person_id)])
	if unfed().is_empty():
		plate = false  # (she gives a plate a man: the last's gone through the bars)


# --- Saved -------------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"laid": laid.duplicate(true), "debts": debts.duplicate(true)}


func from_dict(s: Dictionary) -> void:
	laid = {}
	for pid: String in s.get("laid", {}):
		var e: Dictionary = s.laid[pid]
		laid[pid] = {"day": int(e.day), "h": float(e.h), "n": int(e.n), "came": int(e.came), "done": bool(e.done)}
	debts = {}
	for k: String in s.get("debts", {}):
		var e: Dictionary = s.debts[k]
		debts[k] = {"day": int(e.day), "h": float(e.h), "how": String(e.how), "cents": int(e.cents)}
	cells.clear()
	asked.clear()
	door = {}
	plate = false
	_struck.clear()


func report() -> Dictionary:
	return {"laid": laid.duplicate(true), "debts": debts.duplicate(true), "cells": cells.duplicate(true), "plate": plate, "door": door.duplicate()}
