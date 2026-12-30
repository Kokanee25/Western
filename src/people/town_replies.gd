class_name TownReplies
extends RefCounted
## What Harlan overhears, he can use (#2248; docs/briefs/free-roam-depth.md, step 2): suggested replies on T
## (QuickWord), each open only once he's heard the line it stands on (Speech's `heard`, Overheard's record), and only to
## the one it's for, faced within `near_m`, with no trouble by. No typing, no AI: data (config/replies.json: whose it is,
## what he must have heard, his words) and what each one does:
## - **debt**: someone's said they mean to have their money off a man tonight (`happen.debt.means`), and Harlan tells
##   him so. He goes over and pays, or goes over and has it out there and then (his answer: TownTrouble.answer_of).
## - **account**: the wagonwright put off again over the mine's account: told where the man drinks, he gets up and
##   asks him in front of the room (a dispute), unless he's cold to Harlan or afraid of him.
## - **eight**: the saloon woman's eight dollars to Pueblo: she knows he knows (regard `knows_hers`), and moves off.
## - **bread**: Wiley and the livery's bread: he owns to it, a theft Harlan can take him for (G) or leave lie. The
##   livery man left it out for him, and holds the taking against the deputy (`jailed_his_man`); left lie, Wiley
##   remembers it (`let_it_lie`).
## The deputy's own, on T the same way: the plate for the man in the cell (#2256, TownTomorrow) the paper to serve (#2272,
## TownPapers) and the county's money (TownFines), each keeping its own `replies`, `reply_now`, `reply_text` and `replied` (`_keeper`).
## Used is spent (`done`, saved): a debt's by its evening, the account's for the day, the other two for good.
## A walk to somebody (`errands`) holds its man `called`, as a happening does; a scene or a sleep ends it.

const DATA := "res://config/replies.json"
const KEY := "reply."

var hp: TownHappenings
var folk: ValleyFolk
var d: Dictionary
## Reply id -> the town day it was used.
var done := {}
## Men walking over to somebody: [{kind, who, to, t, ...}].
var errands: Array = []
## What was opened and said: ["open"|"said", the reply, ...] (the tests' and the bridge's).
var log: Array = []
var _look := 0.0
var _heard_ids: Array = []
var _heard_at: Array = []
## Reply id -> the town day its key was last told on the screen.
var _told := {}


func _init(h: TownHappenings, data: Dictionary = {}) -> void:
	hp = h
	folk = h.folk
	d = data if not data.is_empty() else load_data()


static func load_data() -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return v if v is Dictionary else {}


## Does a reply stand on this line (the subtitles make room for it, PlayerWounds)?
static func stands_on(key: String) -> bool:
	if not _keys_read:
		_keys_read = true
		for r: Dictionary in (load_data().get("replies", {}) as Dictionary).values():
			for k: Variant in (r.heard if r.heard is Array else [r.heard]):
				_keys[String(k)] = true
	return _keys.has(key)


## The reply on the screen ("reply.eight"), and how long it's there yet (s).
var _up := ""
var _up_s := 0.0
## The man last faced for one of the deputy's own replies (`at_man`): two may stand side by side with the same words due.
var _at := &""


## In the world, at his place or on his way to or from it.
const ABOUT := [&"in", &"coming", &"going"]

static var _keys := {}
static var _keys_read := false


func _n(k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


func going() -> bool:
	return not errands.is_empty()


# --- What's open ------------------------------------------------------------------------------------------

## The replies open to Harlan now, as the quick word's lines ("reply.debt"): [] with trouble in reach of a word.
func options(p: Node3D, strict := false) -> Array:
	var out: Array = []
	if p == null or not is_instance_valid(p) or (p is Player and (p as Player).drink != null and (p as Player).drink.gun_out()):
		return out
	for id: String in _heard_for():
		if not open_now(id, p, strict).is_empty():
			out.append(KEY + id)
	if not out.is_empty() and not hp.trouble.near(p).is_empty():
		out.clear()
	for k: RefCounted in _keepers():  # (the deputy's own business, to the man he's facing: trouble across the room waits; his own is first, `may_cast`)
		for id: String in k.replies(p, strict):
			out.append(KEY + id)
	return out


## A reply's words are on the screen: it holds while they are, though its man has turned or stepped off (#2248, played:
## the saloon woman moved as T went down, and "That's enough." was said in its place). `strict`: as it stands, no hold.
func held(id := "") -> bool:
	return _up_s > 0.0 and (id == "" or _up == KEY + id)


## The replies whose lines he's heard (near enough: the gate asks again), looked at again only when he hears another or
## the day turns: most evenings none, and nothing more to do.
func _heard_for() -> Array:
	var at := [folk.overheard.lines_n if folk.overheard != null else -1, folk.town_day()]
	if at != _heard_at:
		_heard_at = at
		_heard_ids = []
		for id: String in (d.get("replies", {}) as Dictionary):
			var want: Variant = d.replies[id].heard
			if Speech.holds(&"heard", {"key": want, "today": true} if id == "debt" else want, null):
				_heard_ids.append(id)
	return _heard_ids


## Reply `id` as it stands now, {} if it isn't open: {man, pid, needs, slots, due (the debt's)}. The man first (a
## distance), then his state, then the gate's own word on it (`heard`, its needs).
func open_now(id: String, p: Node3D, strict := false) -> Dictionary:
	var by := _keeper(id)
	if by != null:
		var c: Dictionary = by.reply_now(id, p, strict)
		return c if not c.is_empty() and Speech.why_not(p, _opts(id, c)) == "" else {}
	var r: Dictionary = d.replies[id]
	var up := held(id) and not strict
	var near := _n("near_m", 3.5) + (1.0 if up else 0.0)
	var out := {"pid": StringName(String(r.get("to", ""))), "needs": {"heard": r.heard}, "slots": {}}
	if id == "debt":
		out = _debt_now(p)
		if out.is_empty():
			return {}
	elif done.has(id) and (String(r.get("again", "")) != "day" or int(done[id]) == folk.town_day()):
		return {}
	var m := folk.folk_man(out.pid)
	if m == null or m.global_position.distance_to(p.global_position) > near or not _can_answer(m) or not (up or _faced(p, m)):
		return {}
	if id == "account" and _boss(r) == null:
		return {}
	out["man"] = m
	(out.needs as Dictionary)["to"] = {"alive": true, "awake": true, "within": near + 0.5}
	return out if Speech.why_not(p, _opts(id, out)) == "" else {}


## Who keeps the deputy's own replies, and which of them has `id` (null: one of the overheard's, `d.replies`).
func _keepers() -> Array:
	return [hp.tomorrow] if folk.badge == null else [hp.tomorrow, folk.badge.job.papers, folk.badge.job.fines]


func _keeper(id: String) -> RefCounted:
	if id.begins_with(TownTomorrow.CELL):
		return hp.tomorrow
	if folk.badge == null:
		return null
	return folk.badge.job.papers if id == TownPapers.ID else (folk.badge.job.fines if id in [TownFines.FINE, TownFines.GUN, TownFines.TABLE] else null)


## `pid` as the man reply `id` is for: near, his own man, calm, faced (as `open_now`). {} when he isn't.
func at_man(pid: StringName, id: String, p: Node3D, strict := false) -> Dictionary:
	var up := held(id) and not strict and pid == _at  # (its words are up for him, and no other man)
	var near := _n("near_m", 3.5) + (1.0 if up else 0.0)
	var m := folk.folk_man(pid)
	if m == null or m.global_position.distance_to(p.global_position) > near or not _can_answer(m, ABOUT):
		return {}
	if _faced(p, m):
		_at = pid
	elif not up:
		return {}
	return {"man": m, "pid": pid, "slots": {}, "needs": {"to": {"alive": true, "awake": true, "within": near + 0.5}, "fact": {"nolaw.deputy": true}}}


func _opts(id: String, o: Dictionary) -> Dictionary:
	return {"tier": Speech.Tier.PLAYER, "key": KEY + id, "needs": o.needs, "to": o.man, "silent": true}


## Tonight's debt whose asking has been foretold and not yet come, its man the nearest: the one owed must have said it
## in Harlan's hearing today.
func _debt_now(p: Node3D) -> Dictionary:
	for x: Dictionary in hp.due:
		var w: Array = x.get("with", [])
		if String(x.kind) != "dispute" or w.size() < 2 or not x.has("told") or hp.night_hour() >= float(x.h):
			continue
		var to := StringName(w[0])
		var ow := StringName(w[1])
		var m := folk.folk_man(ow)
		if m == null or hp.money.debt(ow, to) <= 0 or m.global_position.distance_to(p.global_position) > _n("near_m", 3.5):
			continue
		return {"pid": ow, "due": x, "to": to,
				"needs": {"heard": {"key": String((d.replies.debt as Dictionary).heard), "by": String(to), "today": true}},
				"slots": {"they": "She" if hp.trouble.is_woman(to) else "He", "when": TownHappenings.hour_words(float(x.h))}}
	return {}


## The man who's put the account off, at his drink in the world with a while still to sit (`stays_h`), or null.
func _boss(r: Dictionary) -> HumanBody:
	var pid := StringName(String(r.about))
	var m := folk.folk_man(pid)
	if m == null or not hp.is_free(pid) or String(r.at) != String(folk.block_now(folk._person(pid), folk.hour()).get("at", "")):
		return null
	return m if String(r.at) == String(folk.block_now(folk._person(pid), folk.hour() + _n("stays_h", 0.25)).get("at", "")) else null


## Is he his own man, calm, at his day (a player at the cards and the man at the counter too)? `at`: the states he may be in
## (the deputy's own business stops a man on his way along the street as well, ABOUT).
func _can_answer(m: HumanBody, at := [&"in"]) -> bool:
	if TownStrangers.is_one(m.person_id):
		return hp.strangers.present(m.person_id) and not Speech.in_scene(m)
	if not folk.state.get(m.person_id) in at or not m.physiology.is_conscious() or Speech.in_scene(m) or not hp.may_cast(m.person_id, at):
		return false
	var b := m.get_node_or_null(^"Brain") as CivilianBrain
	return b != null and b.may_speak() and TownNews._calm(b)


func _faced(p: Node3D, m: HumanBody) -> bool:
	if not p is Player or (p as Player).camera == null:
		return true  # (the social lab's Harlan has no eyes to turn)
	var far := _n("near_m", 3.5) + 1.0
	return TownLaw.faced(p as Player, m, far) and TownLaw.looked_at(p as Player, m, folk.people, far)


## Harlan's words for `line` ("reply.debt"), as things stand.
func text_of(line: String, p: Node3D) -> String:
	var id := line.trim_prefix(KEY)
	var by := _keeper(id)
	if by != null:
		return "\"%s\"" % by.reply_text(id)
	var o := open_now(id, p)
	return "\"%s\"" % TownScript.fill(String((d.replies[id] as Dictionary).text), o.get("slots", {}))


# --- On the screen ----------------------------------------------------------------------------------------

## Each step: the men on their way, and (once `look_s`) the reply open to you on the screen: told outright the first
## time in a day, then the key's hint while you face him.
func step(delta: float, harlan: Node3D = null) -> void:
	for i in range(errands.size() - 1, -1, -1):
		_errand_step(errands[i], delta)
	_up_s -= delta
	_look -= delta
	if _look > 0.0:
		return
	_look = _n("look_s", 0.25)
	var p := (harlan if harlan != null else hp._player()) as Player
	if p == null or p.wounds == null or not p.input_enabled:
		return
	var o := options(p, true)
	if o.is_empty():
		return
	_up_s = maxf(_up_s if _up == o[0] else 0.0, _n("look_s", 0.25) * 3.0)
	_up = o[0]
	var text := "T: %s" % text_of(o[0], p)
	if int(_told.get(o[0], -1)) != folk.town_day():
		_told[o[0]] = folk.town_day()
		p.wounds.say(text, Cues.read_s(text), false, true)
		_up_s = Cues.read_s(text)
		log.append(["open", o[0], text])
	elif p.wounds.hint_up() in ["", text]:
		p.wounds.hint(text, _n("look_s", 0.25) * 3.0)


# --- Said -------------------------------------------------------------------------------------------------

## Harlan says it: true if it was said (the gate), and then what it does.
func say(line: String, p: Node3D, threat := false) -> bool:
	var id := line.trim_prefix(KEY)
	var by := _keeper(id)
	if by == null and not (d.get("replies", {}) as Dictionary).has(id):
		return false
	var o := open_now(id, p)
	if o.is_empty():
		return false
	if p is Player and (p as Player).wounds != null:
		(p as Player).wounds.unsay("T: " + text_of(line, p))  # (its pinned row is his answer's: played, it was never shown)
	if not Speech.say(p, text_of(line, p), _opts(id, o)):
		return false
	var m: HumanBody = o.man
	hp.log.append(["reply", id, String(m.person_id)])
	log.append(["said", id, String(m.person_id)])
	if by != null:
		by.replied(id, m, p)
		return true
	if id != "debt":
		done[id] = folk.town_day()
	match id:
		"debt":
			_debt(o, p, threat)
		"account":
			_account(m, p)
		"eight":
			_eight(m, p)
		"bread":
			_bread(m, p)
	return true


## The man who owes, told she means to have it: he goes over and pays, or goes over and has it out now.
func _debt(o: Dictionary, p: Node3D, threat: bool) -> void:
	var pid: StringName = o.pid
	hp.due.erase(o.due)
	var ans := TownTrouble.answer_of(hp.trouble.mind_of(pid, {}), &"calm", threat, hp.rng.randf(), hp.trouble._wd().get("mind", {}))
	var pays := ans in ["backs_off", "mouths_goes"] and hp.money.has(pid) > 0
	hp._say(pid, "reply.debt.goes" if pays else "reply.debt.hot", o.to, {}, true, p)
	_send("pay" if pays else "have_it_out", pid, o.to, {"due": o.due})


## The wagonwright, told where the man drinks.
func _account(m: HumanBody, p: Node3D) -> void:
	var r: Dictionary = d.replies.account
	var cold := folk.regard != null and folk.regard.band(m.person_id) in [&"cold", &"afraid"]
	hp._say(m.person_id, "reply.account.no" if cold else "reply.account.goes", StringName(String(r.about)), {}, true, p)
	if cold:
		return
	if folk.regard != null:
		folk.regard.done_to(m.person_id, "took_his_part")
	_send("ask", m.person_id, StringName(String(r.about)))


## The saloon woman: it's hers, and he's been listening. She keeps it of him, and goes and stands elsewhere a while.
func _eight(m: HumanBody, p: Node3D) -> void:
	hp._say(m.person_id, "reply.eight.hers", &"", {}, true, p)
	if folk.regard != null:
		folk.regard.done_to(m.person_id, "knows_hers")
	var away := m.global_position - p.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.FORWARD
	var to := hp.trouble._off_to(m, away, _n("off_m", 4.0))
	# (Played: by the stair, with the tables and you round her, there was no clear line to anywhere and she stayed put.)
	if to == Vector3.INF:
		var sp := folk.spot(String(d.get("off_at", "")))
		if sp.is_empty():
			return
		to = folk.spot_point(sp)[0]
	_send("off", m.person_id, &"", {"at": to, "for": _n("off_s", 25.0) + m.global_position.distance_to(to) / CivilianBrain.WALK})


## Wiley owns to the bread: a theft Harlan knows of, taken for with G, or left lie (`let_lie`, as the day turns).
func _bread(m: HumanBody, p: Node3D) -> void:
	var r: Dictionary = d.replies.bread
	hp._say(m.person_id, "reply.bread.owns", StringName(String(r.about)), {}, true, p)
	hp.open.append({"rid": 0, "thief": String(m.person_id), "owner": String(r.about), "thing": String(r.thing), "known": true,
			"missed": true, "missed_at": folk._abs_hours(), "day": folk.town_day(), "answered": "", "at": m.global_position,
			"left_out": true, "caught": "reply.bread.caught"})
	if p is Player and (p as Player).wounds != null and StoryState.has_fact("nolaw.deputy"):
		(p as Player).wounds.say(String(r.keys), Cues.read_s(String(r.keys)), false, true)


## The day's turned, or been slept through, and he wasn't taken for it.
func let_lie(o: Dictionary) -> void:
	o.answered = "let_lie"
	if folk.regard != null:
		folk.regard.done_to(StringName(String(o.thief)), "let_it_lie")
	hp._close(o, "let_lie")


# --- Walking over to somebody -----------------------------------------------------------------------------

func _send(kind: String, who: StringName, to: StringName, extra := {}) -> void:
	var e := {"kind": kind, "who": who, "to": to, "t": 0.0, "aim": 0.0}
	e.merge(extra)
	errands.append(e)
	folk.state[who] = &"called"
	hp.log.append(["errand", kind, String(who), String(to)])


func _errand_step(e: Dictionary, delta: float) -> void:
	var m := folk.folk_man(e.who)
	var o := folk.folk_man(e.to) if e.to != &"" else null
	if m == null or not m.physiology.is_conscious() or folk.state.get(e.who) != &"called" \
			or (e.to != &"" and (o == null or not o.physiology.is_conscious())):
		_off(e, "broken")
		return
	e.t = float(e.t) + delta
	e.aim = float(e.aim) - delta
	var there: Vector3 = o.global_position if o != null else e.at
	var far := Vector2(m.global_position.x - there.x, m.global_position.z - there.z).length()
	if e.kind == "off":
		if float(e.t) >= float(e["for"]):
			_off(e, "back")
			return
	elif far <= _n("by_m", 1.8) and float(e.t) >= _n("say_first_s", 2.5):
		_there(e, m, o)
		return
	elif float(e.t) > _n("walk_s", 40.0):
		# (No way through to her: across the room will do for a quarrel, not for money put in a hand.)
		if e.kind != "pay" and far <= float(hp._dd().get("near_m", 6.0)):
			_there(e, m, o)
		else:
			_off(e, "never_got_there")
		return
	if float(e.aim) > 0.0 or float(e.t) < _n("answer_s", 1.2):
		return  # (he says his piece to you first)
	e.aim = 1.0 if e.kind != "off" else INF
	var b := m.get_node_or_null(^"Brain") as CivilianBrain
	if b == null:
		return
	folk.roster._stand_up(b)  # (sat at a table he's sent nowhere: his chair keeps him)
	if o == null:
		b.go_to(there, there + (there - m.global_position).normalized())
		return
	var side := there - m.global_position
	side.y = 0.0
	# (One sat at a table is come to from behind his chair: his table and its other chairs shut every other side, and the
	# wagonwright, played, stood forty seconds at the end of his own.)
	if String(o.pose).begins_with("sit"):
		side = -o.global_basis.z
		side.y = 0.0
	b.go_to(there - (side.normalized() if side.length() > 0.05 else Vector3.FORWARD) * _n("stop_m", 1.1), there + Vector3.UP * 1.5)


## He's there: the money in her hand, or it's had out.
func _there(e: Dictionary, m: HumanBody, o: HumanBody) -> void:
	_off(e, "there")
	var p := hp._harlan_now()
	if e.kind == "pay":
		var due := hp.money.debt(e.who, e.to)
		var n := hp.money.settle(e.who, e.to)
		if n <= 0:
			return
		m.face(o.global_position + Vector3.UP * 1.5)
		hp._say(e.who, "reply.debt.pays" if n >= due else "happen.debt.pays.part", e.to, {"sum": TownMoney.words(n)}, true)
		var by := p != null and p.global_position.distance_to(o.global_position) <= _n("thanks_m", 14.0)
		if by:
			hp._later.append([3.0, func() -> void:
				if is_instance_valid(p):
					hp._say(e.to, "reply.debt.thanks", e.who, {}, true, p)])
		hp.trouble.paid_over(e.who, e.to, n, o.global_position, p, "reply")
		return
	var c := hp._dispute_cast_of(e.who, e.to)
	if c.is_empty():
		hp.log.append(["reply_no_cast", String(e.kind)])
		_due_back(e)
		return
	if e.kind == "ask":
		c["first"] = "reply.account.asks"
	hp._start_dispute(c)


func _off(e: Dictionary, why: String) -> void:
	errands.erase(e)
	if folk.state.get(e.who) == &"called":
		folk.state[e.who] = &"in"
		folk._due[e.who] = true
	if why != "there":
		_due_back(e)
	hp.log.append(["errand_end", String(e.kind), why, String(e.who)])


## He never got to her: she'll ask at her own hour after all.
func _due_back(e: Dictionary) -> void:
	if e.has("due") and not hp.due.has(e.due):
		hp.due.append(e.due)


## A scene, the story or the hours passing: everyone on his way goes back to his day.
func stand_aside() -> void:
	for e: Dictionary in errands.duplicate():
		_off(e, "stood_aside")


# --- Saved ------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var out := {"done": done.duplicate()}
	# (An open theft isn't kept past a save, TownHappenings.from_dict: the bread left lie is.)
	for o: Dictionary in hp.open:
		if o.has("left_out") and String(o.answered) == "":
			out["left_lie"] = {"thief": String(o.thief), "owner": String(o.owner), "thing": String(o.thing), "day": int(o.day)}
	return out


func from_dict(s: Dictionary) -> void:
	done = {}
	for id: String in s.get("done", {}):
		done[id] = int(s.done[id])
	errands.clear()
	_told.clear()
	if s.has("left_lie"):
		let_lie((s.left_lie as Dictionary).duplicate())
