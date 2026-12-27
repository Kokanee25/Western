class_name TownPapers
extends RefCounted
## Papers to serve (#2272; docs/briefs/free-roam-depth.md step 4, "Debts and papers"; data config/deputy.json `papers`,
## whose _doc has the fee's source and the rules; lines docs/scripts/town.json, scene `deputy`, and `reply.paper.*`).
## Held by TownDeputy, whose errand says the doctor's part (`day_lines`, `morning`, `answer`, `said`):
##
## - **Given**: one at a time, from `list`: whose it is, who wants it served, over what. A debt's (`debt`) only while
##   TownMoney has it owing.
## - **Served**: T at the man, faced (TownReplies: `replies`, `reply_now`, `replied`). He takes it as his mind has it; it's
##   served however he takes it. The news has it (TownNews.law `served`), and the one who wanted it is obliged.
## - **The doctor**: has heard it's served, or asks; a yes is a yes to him, till the one who wanted it served comes to
##   say it never was (`not_served`): the charge `lied`. Served late but before that, nobody knows.
## - **The fee**: a paper he has as served is on the next wage, once.
## - **What came of it**: `court_days` on, a debt's paid as far as the man's pocket goes; the mine asks for time.

const DOC := FetchHelp.DOCTOR
const ID := "paper.serve"

var job: TownDeputy
var vf: ValleyFolk
## Paper id -> {whom, by, sum, debt, day (given), state ("given", "served", "off": nobody left to serve or sue), on (the day
## it was served), rid (its news), known (he has it as served), known_day, word (his last answer's day), lied (the day of
## a yes that wasn't so), told (the news that it wasn't), paid (the fee), came (what came of it), came_said}.
var held := {}


func _init(j: TownDeputy = null) -> void:
	job = j
	vf = j.vf if j != null else null


func _d() -> Dictionary:
	return job.d.get("papers", {})


func _n(k: String, dflt: float) -> float:
	return float(_d().get(k, dflt))


func _hp() -> TownHappenings:
	return vf.happen


## Is he about the town at all: alive, on its books?
func _about(pid: StringName) -> bool:
	return not vf._person(pid).is_empty() and not vf.gone_for_good.has(pid)


func _state(id: String) -> String:
	return String((held.get(id, {}) as Dictionary).get("state", ""))


## The paper in your coat: given and not served. "" none.
func in_hand() -> String:
	for id: String in held:
		if _state(id) == "given":
			return id
	return ""


# --- Each look --------------------------------------------------------------------------------------------

func look() -> void:
	var today := vf.town_day()
	for id: String in held:
		var e: Dictionary = held[id]
		if e.state == "given" and not (_about(StringName(e.whom)) and _about(StringName(e.by))):
			e.state = "off"
		# A yes that wasn't so: whoever wanted it served comes to the doctor about it, the morning after.
		# Caught at it once, he waits for the man's own word that he's got it: the man brings it, the morning after.
		if e.state == "served" and int(e.get("caught", 0)) > 0 and not bool(e.known) and today > int(e.on) and vf.hour() >= _n("told_h", 6.5) \
				and vf.news != null and not job._has(int(e.rid), &"served"):
			vf.news._told(StringName(e.whom), DOC, int(e.rid))
		if e.state == "given" and int(e.lied) >= 0 and int(e.told) == 0 and today > int(e.lied) and vf.hour() >= _n("told_h", 6.5) and vf.news != null:
			e.told = int(vf.news.law(&"not_served", null, null, vf.places.at(&"doctor") if vf.places != null and vf.places.has(&"doctor") else Vector3.ZERO, {"whom": StringName(e.by)}).id)
			vf.news._told(StringName(e.by), DOC, int(e.told))
			job._note("not_served", [id])
		if e.state == "served" and bool(e.known) and String(e.came) == "" and today >= int(e.on) + int(_n("court_days", 3)):
			_court(id, e)


## Its day has come: a debt paid as far as he can; the mine's asks for time.
func _court(id: String, e: Dictionary) -> void:
	var whom := StringName(e.whom)
	var by := StringName(e.by)
	if not bool(e.debt):
		e.came = "time"
	elif not _about(whom) or not _about(by) or _hp() == null or _hp().money.debt(whom, by) <= 0:
		e.came = "none"  # (settled between them, or nobody left to pay or be paid)
	else:
		var due := _hp().money.debt(whom, by)
		var n := _hp().money.settle(whom, by)
		e["got"] = n
		e.came = "paid" if n >= due else ("part" if n > 0 else "broke")
		if n > 0 and vf.regard != null:
			vf.regard.done_to(by, "got_his_money")
	job._note("came", [id, e.came])


# --- What the doctor has to say ---------------------------------------------------------------------------

func _slots(e: Dictionary) -> Dictionary:
	var whom := vf.news.name_of(StringName(e.whom)) if vf.news != null else "him"
	return {"whom": whom, "Whom": TownDeputy._cap(whom), "owner": vf.news.name_of(StringName(e.by)) if vf.news != null else "somebody",
			"sum": TownMoney.words(int(e.sum))}


## One to give you now: nothing out already, `every_days` since the last, and there to be served.
func _next() -> Dictionary:
	var today := vf.town_day()
	for id: String in held:
		var e: Dictionary = held[id]
		if e.state == "given" or (e.state == "served" and not bool(e.known)) or today < int(e.day) + int(_n("every_days", 3)):
			return {}
	for x: Dictionary in _d().get("list", []):
		if held.has(String(x.id)) or not _about(StringName(String(x.whom))) or not _about(StringName(String(x.by))):
			continue
		if String(x.get("on", "")) == "payday" and not Calendar.is_payday(today):
			continue
		if vf.law != null and vf.law.kept.has(String(x.whom)):
			continue
		var sum := int(x.get("sum", 0))
		if bool(x.get("debt", false)):
			sum = _hp().money.debt(StringName(String(x.whom)), StringName(String(x.by))) if _hp() != null else 0
			if sum <= 0:
				continue
		return {"id": String(x.id), "whom": String(x.whom), "by": String(x.by), "sum": sum, "debt": bool(x.get("debt", false))}
	return {}


## In the day, when he's nothing else to say: a paper to give you.
func day_lines() -> Array:
	if not FolkDayBook.in_hours(vf.hour(), _d().get("hours", [9.0, 21.0])):
		return []
	var x := _next()
	if x.is_empty():
		return []
	return [job._line(_own("deputy.paper.give", x), _slots(x)), job._line(_own("deputy.paper.fee", x), _slots(x), {"paper_given": x})]


## `line` as this paper has it, if it has its own.
func _own(line: String, x: Dictionary) -> String:
	var id := "%s.%s" % [line, x.id]
	return id if TownScript.has_words(id) else line


## In the morning: what came of one, one never served that he was told was, one he's heard is, or one he asks after.
func morning() -> Array:
	var today := vf.town_day()
	for id: String in held:
		var e: Dictionary = held[id]
		if String(e.came) != "" and not bool(e.came_said):
			if e.came == "none":
				e.came_said = true
				continue
			var s := _slots(e)
			s["sum"] = TownMoney.words(int(e.get("got", 0)) if int(e.get("got", 0)) > 0 else int(e.sum))
			return [job._line("deputy.paper.came." + String(e.came), s, {"paper_came": id})]
		if e.state == "off" or int(e.day) >= today:
			continue
		if e.state == "given" and int(e.lied) >= 0 and job._has(int(e.told), &"not_served"):
			return [job._line("deputy.paper.lied", _slots(e), {"paper_lied": id})]
		if bool(e.known):
			continue
		if e.state == "served" and job._has(int(e.rid), &"served"):
			return [job._line("deputy.paper.heard", _slots(e), {"paper_heard": id})]
		if int(e.word) < 0 or today >= int(e.word) + int(_n("ask_days", 3)) or (e.state == "served" and int(e.word) < today):
			return [job._line("deputy.paper.asks", _slots(e), {"ask": "paper", "paper": id})]
	return []


## Your answer to "Has he got it?".
func answer(id: String, g: StringName) -> Array:
	var e: Dictionary = held.get(id, {})
	if e.is_empty():
		return []
	e.word = vf.town_day()
	if g != &"nod":
		return [job._line("deputy.paper.no" if g == &"shake" else "deputy.paper.silent", _slots(e))]
	if e.state == "given":
		e.lied = vf.town_day()
		e.told = 0
	job._note("paper_yes", [id, e.state])
	if int(e.get("caught", 0)) > 0:  # (told him so before, and it wasn't: no dollar on your word)
		return [job._line("deputy.paper.prove", _slots(e))]
	_known(e)
	return [job._line("deputy.paper.good", _slots(e))]


func _known(e: Dictionary) -> void:
	e.known = true
	e.known_day = vf.town_day()
	if e.state == "served":
		job._told_you(int(e.rid))


## One of his lines said: what it settles.
func said(x: Dictionary) -> void:
	if x.has("paper_given"):
		var g: Dictionary = x.paper_given
		held[String(g.id)] = {"whom": String(g.whom), "by": String(g.by), "sum": int(g.sum), "debt": bool(g.debt), "day": vf.town_day(), "state": "given",
				"on": -1, "rid": 0, "known": false, "known_day": -1, "word": -1, "lied": -1, "told": 0, "paid": false, "came": "", "came_said": false}
		var p := job.badge._player()
		if p != null and p.wounds != null:
			var t := String(job.d.keys.paper).format(_slots(g))
			p.wounds.say(t, Cues.read_s(t), false, true)
	if x.has("paper_heard"):
		_known(held[x.paper_heard])
	if x.has("paper_came"):
		held[x.paper_came].came_said = true
	if x.has("paper_lied"):
		var e: Dictionary = held[x.paper_lied]
		job._told_you(int(e.told))
		e.known = false
		e["caught"] = 1
		e.lied = -1
		e.word = vf.town_day()
		job.lied()


# --- The fee ------------------------------------------------------------------------------------------------

## The papers he has as served and hasn't paid you for.
func unpaid() -> Array:
	return held.keys().filter(func(id: String) -> bool: return bool(held[id].known) and not bool(held[id].paid))


func fee() -> int:
	return unpaid().size() * int(_n("fee_c", 0.0))


func pay(ids: Array) -> void:
	for id: String in ids:
		if held.has(id):
			held[id].paid = true


# --- T: serving it (TownReplies says them) ----------------------------------------------------------------------

func replies(p: Node3D, strict := false) -> Array:
	return [ID] if in_hand() != "" and not reply_now(ID, p, strict).is_empty() else []


func reply_now(id: String, p: Node3D, strict := false) -> Dictionary:
	var k := in_hand()
	if k == "" or not TownBadge.worn():
		return {}
	return _hp().replies.at_man(StringName(String(held[k].whom)), id, p, strict)


func reply_text(_id: String) -> String:
	return String((job.d.get("replies", {}) as Dictionary).get(ID, ""))


## Handed over: his however he takes it.
func replied(_id: String, m: HumanBody, p: Node3D) -> void:
	var k := in_hand()
	if k == "":
		return
	var e: Dictionary = held[k]
	var hp := _hp()
	e.state = "served"
	e.on = vf.town_day()
	if vf.news != null:
		e.rid = int(vf.news.law(&"served", m, p, m.global_position).id)
	if vf.regard != null:
		vf.regard.done_to(m.person_id, "served_him")
		vf.regard.done_to(StringName(e.by), "served_for_him")
	if bool(e.known):  # (he's had your word for it already; and a complaint of it is put right)
		job._told_you(int(e.rid))
		job._told_you(int(e.told))
	var ans := TownTrouble.answer_of(hp.trouble.mind_of(m.person_id, {}), &"order", false, hp.rng.randf(), hp.trouble._wd().get("mind", {}))
	var how := "takes" if ans == "backs_off" else ("throws" if ans == "escalates" else "sour")
	var line := "reply.paper.%s.%s" % [how, k]
	hp._say(m.person_id, line if TownScript.has_words(line) else "reply.paper." + how, StringName(e.by), {}, true, p)
	hp.log.append(["served", k, String(m.person_id), how])
	job._note("served", [k, how])
	# The one who wanted it, if he's by and looking.
	var o := vf.folk_man(StringName(e.by))
	if o != null and o.global_position.distance_to(m.global_position) <= _n("thanks_m", 14.0):
		hp._later.append([_n("thanks_s", 5.0), func() -> void:
			if is_instance_valid(o) and is_instance_valid(p):
				hp._say(StringName(e.by), "reply.paper.thanks", StringName(e.whom), {}, true, p)])


# --- Speech, saved, and the bridge's ------------------------------------------------------------------------------

func speech(want: String) -> bool:
	match want:
		"paper":  # (one out, or to be given)
			return in_hand() != "" or not _next().is_empty()
		"paper_served":
			return held.values().any(func(e: Dictionary) -> bool: return e.state == "served" and job._has(int(e.rid), &"served"))
		"paper_lied":
			return held.values().any(func(e: Dictionary) -> bool: return e.state == "given" and job._has(int(e.told), &"not_served"))
		"paper_out":  # (given, and not known to him as served)
			return held.values().any(func(e: Dictionary) -> bool: return e.state != "off" and not bool(e.known))
		"paper_came":
			return held.values().any(func(e: Dictionary) -> bool: return String(e.came) != "" and not bool(e.came_said))
	return false


func to_dict() -> Dictionary:
	return held.duplicate(true)


func from_dict(s: Dictionary) -> void:
	held = s.duplicate(true)
