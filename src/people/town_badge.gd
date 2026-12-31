class_name TownBadge
extends RefCounted
## The doctor, acting sheriff, and the badge he can take back (#2231, free roam's depth step 1; data config/badge.json,
## whose _doc has the rules; Sean, 2026-12-24: the doctor takes it).
##
## - **What he knows** (`heard`): of his own versions of the town's news (TownNews: what he saw, or was told, true or
##   gone wrong on the way), those that lay something at Harlan's door since the badge was pinned on. Kept here once
##   heard: small news he was only told fades from the town's in a night, not from his.
## - **What he does** (`due`): a word first ("I'll have that badge if I hear it again."), and for a thing done after that
##   word, the badge. He comes out to find Harlan and says it to him; it's so once it's said out loud, not before.
## - **The badge gone**: the story's `nolaw.deputy` isn't set any more, so everything that asks for it stops of itself
##   (the lines' needs, TownLaw, the drunk's jibes); `badge.taken` is the day. `Speech.unsworn` sees to "Deputy".
##
## Everything else he has to say to the deputy goes out on the same errand (#2259, TownDeputy `job`: the wage, the round,
## who's in the cells, how you've kept the town): after a word about the badge, or by itself. A question of his waits for a
## nod or a shake of the head (`ask`).
##
## The word and the loss are StoryState facts (`badge.word`: the last news record when he gave it; `badge.taken`), so
## a mission's retry and a save have them with the rest of the story; `heard` is saved with the folk (FolkSave).

const DATA := "res://config/badge.json"
const DEPUTY := "nolaw.deputy"
const WORD := "badge.word"
const TAKEN := "badge.taken"

var vf: ValleyFolk
var d := {}
## News record id (as text) -> the charge it is (`charges`' keys).
var heard := {}
## The deputy's job (#2259).
var job: TownDeputy
## His errand to Harlan, {} for none: {kind ("word", "take", "job"), charge, rid, phase ("come", "talk", "ask"), t, say:
## [[id, text, what it settles]], wait}.
var cur := {}
## What happened, in order: [what, charge, the folk's seconds].
var log: Array = []
var _look := 0.0
var _near_s := 0.0
var _again_at := -INF


func _init(f: ValleyFolk = null, data: Dictionary = {}) -> void:
	vf = f
	d = data if not data.is_empty() else load_data()
	job = TownDeputy.new(self)


static func load_data() -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return v if v is Dictionary else {}


func _n(k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


static func worn() -> bool:
	return StoryState.get_fact(DEPUTY, false) == true


# --- What he's heard ------------------------------------------------------------------------------------

## What the doctor's version `v` of record `rid` lays at Harlan's door ("" nothing).
func charge_of(rid: int, v: Dictionary) -> String:
	var r := vf.news.record(rid)
	if v.is_empty() or r.is_empty() or r.story or v.who != TownNews.HARLAN or not _since_sworn(r):
		return ""
	match TownNews.kind_of(v):
		&"killing", &"shooting":
			if not _townsman(v.whom) or vf.news.had_cause(FetchHelp.DOCTOR, rid):
				return ""
			return "killed" if v.dead or _died(StringName(v.whom)) else "shot"
		&"beaten":
			return "beaten" if _townsman(v.whom) else ""
		&"law":
			if v.law == &"lied":
				return "lied"  # (to his face, about the round: TownDeputy.answer)
			if v.law == &"kept":
				return "kept"  # (the county's money: TownFines)
			if v.law == &"robbed":
				return "robbed"  # (a man held up: TownManners.rob)
			return "let_go" if v.law == &"let_go" and v.get("grave", false) else ""
		&"bar":
			return "drunk" if v.bar == &"drunk" else ""
		&"cheat":
			return "cheated" if v.cards == &"cheated" else ""
	return ""


func _townsman(id: StringName) -> bool:
	var p := vf._person(id)
	return TownStrangers.is_one(id) or (not p.is_empty() and not p.has("act"))  # (a stranger's a man like any other, #2279)


## Is he dead since (of a ball he was only shot with, as the doctor was told it)? The doctor had the seeing to him.
func _died(id: StringName) -> bool:
	return vf.gone_for_good.has(id) or vf.state.get(id) == &"dead"


## Done since the badge was pinned on him.
func _since_sworn(r: Dictionary) -> bool:
	var w: Array = StoryState.when.get(DEPUTY, [1, -1.0])
	return int(r.day) > int(w[0]) or (int(r.day) == int(w[0]) and float(r.hour) >= float(w[1]))


## Take in what he's heard of since the last look.
func listen() -> void:
	for rid: int in (vf.news.versions.get(FetchHelp.DOCTOR, {}) as Dictionary):
		var k := str(rid)
		if heard.has(k):
			if heard[k] == "shot" and _died(StringName(vf.news.version_of(FetchHelp.DOCTOR, rid).get("whom", &""))):
				heard[k] = "killed"  # (he's died of it)
				_note("heard", "killed")
			continue
		_ask_the_man(rid)
		var c := charge_of(rid, vf.news.version_of(FetchHelp.DOCTOR, rid))
		if c != "":
			heard[k] = c
			_note("heard", c)


## A hold-up he's heard of with nobody's name on it: he asks the man it was done to, who knows. A man shot, and nobody
## says by whom: he asks one who saw.
func _ask_the_man(rid: int) -> void:
	var v := vf.news.version_of(FetchHelp.DOCTOR, rid)
	if TownNews.has_shot(v) and v.who == &"" and v.whom != &"":
		for pid: StringName in vf.news.versions:
			var saw := vf.news.version_of(pid, rid)
			if not saw.is_empty() and saw.how == &"saw" and saw.whom == v.whom and saw.who != &"":
				v.who = saw.who
				v.wrong = ""
				return
	if v.get("law", &"") != &"robbed" or v.who != &"" or not vf.folk_man(StringName(v.whom)) is HumanBody:
		return
	var his := vf.news.version_of(StringName(v.whom), rid)
	if not his.is_empty() and his.who != &"":
		v.who = his.who
		v.wrong = ""


## What he has to say to Harlan now: {kind: "word" or "take", charge, rid}, the gravest first; {} nothing.
func due() -> Dictionary:
	if not worn():
		return {}
	var after := int(StoryState.get_fact(WORD, 0))
	for c: String in d.get("charges", {}):
		if heard.values().count(c) < int((d.charges[c] as Dictionary).get("times", 1)):
			continue
		for k: String in heard:
			var now := bool((d.charges[c] as Dictionary).get("at_once", false))  # (a man who's died since the word for shooting him, too)
			if heard[k] == c and (int(k) > after or now):
				return {"kind": "take" if StoryState.has_fact(WORD) or now else "word", "charge": c, "rid": int(k)}
	return {}


# --- Coming to say it -----------------------------------------------------------------------------------

func step(delta: float) -> void:
	if not worn():
		if not cur.is_empty() and cur.phase == "come":
			_end("no badge to take")
		if cur.is_empty():
			return
	job.step(delta, _player())
	if not cur.is_empty():
		_run(delta)
		return
	_look += delta
	if _look < _n("look_s", 1.0):
		return
	var dt := _look
	_look = 0.0
	listen()
	var what := due()
	if what.is_empty() and not job.lines().is_empty():
		what = {"kind": "job", "charge": "", "rid": 0}
	var p := _player()
	if what.is_empty() or p == null or vf._ran < _again_at or not _may_come(p):
		_near_s = 0.0
		return
	_near_s += dt
	if _near_s >= _n("after_s", 6.0):
		_near_s = 0.0
		_set_out(what, p)


func _player() -> Player:
	return vf.get_tree().get_first_node_in_group(&"player") as Player if vf.is_inside_tree() else null


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _busy(p: Player) -> bool:
	return vf._story_on() or (p.sleep != null and p.sleep.sleeping) or TownManners.floored(p) \
			or (vf.day_one != null and not vf.day_one.cur.is_empty()) \
			or (vf.fetch != null and vf.fetch.calls.any(func(c: Dictionary) -> bool: return c.man == null or c.man == vf.folk_man(FetchHelp.DOCTOR)))


## Is he free to come, and Harlan near enough to be come for?
func _may_come(p: Player) -> bool:
	if _busy(p) or not FolkDayBook.in_hours(vf.hour(), d.get("hours", [7.0, 22.0])) \
			or not vf.state.get(FetchHelp.DOCTOR) in [&"in", &"coming", &"going", &"out"]:
		return false
	var where := vf.doctor_where()
	if where.is_empty():
		return false
	var man := vf.folk_man(FetchHelp.DOCTOR)
	if man != null and not TownNews._calm(man.get_node_or_null(^"Brain") as CivilianBrain):
		return false
	return _flat(where.at, p.global_position) <= _n("near_m", 70.0)


func _set_out(what: Dictionary, p: Player) -> void:
	var man := vf.call_out(FetchHelp.DOCTOR)
	var b := man.get_node_or_null(^"Brain") as CivilianBrain if man != null else null
	if b == null:
		_again_at = vf._ran + _n("again_s", 90.0)
		return
	cur = what.duplicate()
	cur.merge({"phase": "come", "t": 0.0, "man": man, "brain": b})
	b.chores = []
	b.chore = null
	b.walk_speed = _n("walk_mps", 1.6)
	_to(p)
	_note("comes", String(cur.charge))


## Up to him where he is now, stopping short.
func _to(p: Player) -> void:
	var from: Vector3 = (cur.man as HumanBody).global_position - p.global_position
	from.y = 0.0
	(cur.brain as CivilianBrain).go_to(p.global_position + (from.normalized() if from.length() > 0.1 else Vector3.FORWARD) * _n("stop_m", 1.8) * 0.9,
			p.global_position)
	cur["to"] = p.global_position


func _run(delta: float) -> void:
	var p := _player()
	var man: HumanBody = cur.man if is_instance_valid(cur.man) else null
	if p == null or man == null or vf.state.get(FetchHelp.DOCTOR) != &"called" or not TownNews._calm(cur.brain) or _busy(p):
		_end("dropped")
		return
	cur.t += delta
	var off := man.global_position.distance_to(p.global_position)
	if cur.phase == "come":
		if off <= _n("stop_m", 1.8) + 0.3 and cur.brain.senses != null and cur.brain.senses.sees(p):
			cur.phase = "talk"
			cur["say"] = _piece()
			cur["wait"] = 0.0
		elif cur.t > _n("come_s", 120.0):
			_end("never got to you")
		else:
			# By you and not seeing you (you took a step as he came: he stands facing where you were): he comes to you again.
			cur["by"] = float(cur.get("by", 0.0)) + delta if off <= _n("stop_m", 1.8) + 0.3 else 0.0
			if (cur.to as Vector3).distance_to(p.global_position) > 1.5 or cur.by > 1.5:
				cur.by = 0.0
				_to(p)
		return
	if off > _n("leave_m", 6.0):
		_end("walked off")
		return
	man.face(p.global_position + Vector3.UP * 1.5)
	cur.wait -= delta
	if cur.phase == "ask":
		_ask_step(p, man, delta)
		return
	if cur.wait > 0.0:
		return
	if (cur.say as Array).is_empty():
		job.said_all()
		_end("done")
		return
	var l: Array = cur.say[0]
	if not Speech.say(man, String(l[1]), {"tier": Speech.Tier.PLAYER, "key": String(l[0]), "to": p}):
		cur.wait = 0.5  # (not his moment: he waits for it, till `come_s` is out)
		if cur.t > _n("come_s", 120.0):
			_end("couldn't say it")
		return
	(cur.say as Array).pop_front()
	cur.wait = Speech.seconds_of(String(l[1])) + _n("gap_s", 0.7)
	vf.heard.append([String(man.person_id), String(l[0]), String(l[1])])
	# So once he's said it, and not before.
	if l[0] == "badge.word":
		StoryState.set_fact(WORD, vf.news.records.size(), vf.town_day(), vf.hour())
		_note("word", String(cur.charge))
	elif l[0] in ["badge.take", "badge.take.now"]:
		_take(man, p)
	elif l.size() > 2:
		job.said(l)
		if (l[2] as Dictionary).has("ask"):
			cur.phase = "ask"
			cur["asked_s"] = 0.0
			cur["gesture"] = HeadGesture.new()


## All he's come to say: the badge first, then the job.
func _piece() -> Array:
	match String(cur.kind):
		"take":
			return _words("take", String(cur.charge), int(cur.rid)) + job.pay_off()
		"word":
			return _words("word", String(cur.charge), int(cur.rid)) + job.lines(true)
	return job.lines()


const ASK_KEYS_S := 1.0
## He's asked, and waits on a nod or a shake of the head given facing him; nothing given is its own answer.
func _ask_step(p: Player, man: HumanBody, delta: float) -> void:
	# (A second into the question, not at its end: played blind, #2292, he'd turned away before it said how to answer.)
	if cur.asked_s < ASK_KEYS_S and cur.asked_s + delta >= ASK_KEYS_S and p.wounds != null:
		p.wounds.say(_ask_keys(), Cues.read_s(_ask_keys()), false, true)
	cur.asked_s += delta
	var g: StringName = (cur.gesture as HeadGesture).feed(rad_to_deg(p.rotation.y), p.get_pitch_degrees(), delta)
	if g != &"" and not TownLaw.faced(p, man, 5.0, 40.0):
		g = &""
	if g == &"" and float(cur.asked_s) < float((job.d.get("morning", {}) as Dictionary).get("answer_s", 10.0)):
		return
	if p.wounds != null:
		p.wounds.unsay(_ask_keys())
	cur.phase = "talk"
	cur.wait = 0.4
	cur.say = job.answer(g) + job.recount(cur.say)


func _ask_keys() -> String:
	return job.ask_keys()


## The badge is off him.
func _take(man: HumanBody, p: Player) -> void:
	StoryState.clear(DEPUTY)
	StoryState.set_fact(TAKEN, vf.town_day(), vf.town_day(), vf.hour())
	_note("taken", String(cur.charge))
	for k: String in heard.keys():
		if bool((d.charges.get(heard[k], {}) as Dictionary).get("at_once", false)):
			heard.erase(k)  # (he's had the badge for it)
	var r := vf.news.law(&"badge_taken", man, p, man.global_position, {"whom": man.person_id, "grave": true})
	vf.news.said(man.person_id, int(r.id))  # (he's no need to tell you)
	if p.wounds != null:
		p.wounds.say(String(d.get("taken_prompt", "")), 5.0)


## His lines for it, each [id, text]: what he's heard, then what he does about it.
func _words(kind: String, charge: String, rid: int) -> Array:
	var v := vf.news.version_of(FetchHelp.DOCTOR, rid)
	var whom := StringName(v.get("whom", vf.news.record(rid).get("whom", &"")))
	var name := "me" if whom == FetchHelp.DOCTOR else vf.news.name_of(whom)
	var slots := {"whom": name, "Whom": name.left(1).to_upper() + name.substr(1)}
	# ("Now it's the miner", when it was the miner last time too: "The miner, again.")
	var same := whom != &"" and heard.keys().any(func(k: String) -> bool:
			return int(k) != rid and int(k) <= int(StoryState.get_fact(WORD, 0)) and vf.news.record(int(k)).get("whom", &"") == whom)
	var ids := ["badge.heard." + charge, "badge.word"]
	if kind == "take":
		# (No word before it, `at_once`: what he's heard, and the badge.)
		ids = ["badge.again.same" if same else "badge.again." + charge, "badge.take", "badge.taken"] if StoryState.has_fact(WORD) \
				else ["badge.heard." + charge, "badge.take.now", "badge.taken"]
	return ids.map(func(id: String) -> Array: return [id, TownScript.pick([id], TownScript.seed_of("doctor", "%s:%d" % [id, rid]), slots)]) \
			.filter(func(l: Array) -> bool: return l[1] != "")


func _end(why: String) -> void:
	_note(why, String(cur.get("charge", "")))
	if is_instance_valid(cur.get("brain")):
		(cur.brain as CivilianBrain).walk_speed = CivilianBrain.WALK
	cur = {}
	vf.call_over(FetchHelp.DOCTOR)
	_again_at = vf._ran + _n("again_s", 90.0)


func _note(what: String, charge: String) -> void:
	log.append([what, charge, snappedf(vf._ran, 0.1)])


# --- Saved, and for the bridge --------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"heard": heard.duplicate(), "job": job.to_dict()}


func from_dict(s: Dictionary) -> void:
	heard = (s.get("heard", {}) as Dictionary).duplicate()
	job.from_dict(s.get("job", {}))
	cur = {}
	_again_at = -INF


func report() -> Dictionary:
	return {"worn": worn(), "heard": heard.duplicate(), "due": due(), "word": StoryState.get_fact(WORD), "taken": StoryState.get_fact(TAKEN),
			"coming": String(cur.get("phase", "")), "log": log.slice(-20), "job": job.report()}
