class_name TownFines
extends RefCounted
## The county's money in the deputy's pocket (#2272; docs/briefs/free-roam-depth.md step 4, "Fines" and "Licence and other
## fees"; data config/deputy.json `fines` and `table`, whose _doc has the sources and the rules; lines
## docs/scripts/town.json, scenes `deputy`, `badge` and `reply.fine.*`, `reply.table.*`). Held by TownDeputy, as TownPapers is.
##
## - **A fine**: a man who's been at fists in town (`offence`, TownHappenings' fights) can be told to pay, T, that day. He
##   pays out of his own pocket (TownMoney) as his mind has it, or won't, or hasn't it: then there's G and the jail.
## - **A gun fired in town** (#2286, StrangersGuns._on_shot): the same, on `gun_c`, at a man who's let one off today; one of the
##   strangers can be told once they've been stopped and are on their way (`_open_to`).
## - **The card table's fee**: the first of the month, once the doctor's asked for it: T at the barkeep.
## - **Turned in or kept**: what's taken is in your purse, and on `takes`. The doctor asks in the morning: a nod hands over
##   what's yours to hand, oldest first (TownMoney.county, his book); a shake or nothing says there's none. He asks once
##   he's heard of the fighting or the fine, and of a payday (`_talk`): otherwise nobody's told him there's anything to ask for.
## - **When the book and the talk don't agree**: he goes by what he's heard (TownNews `fined`, `table_paid`). Heard as you
##   deny it, he says so and asks again; heard after, or denied again, it's `kept`: a charge against the badge
##   (config/badge.json), and it's stopped out of the next wage. Never heard, it's yours. The barkeep, asked, always says.

const DOC := FetchHelp.DOCTOR
const FINE := "fine.fight"
const GUN := "fine.gun"
const TABLE := "fine.table"
const KEEPER := &"barkeep"

var job: TownDeputy
var vf: ValleyFolk
## Who's been fighting today and isn't fined for it: person -> the town day. (A save is at dawn: not kept.)
var offences := {}
## Who's let a gun off in town today, the same.
var shots := {}
## Who's said he won't pay, or can't: person -> the day.
var refused := {}
## Money taken for the county: [{n, kind ("fight", "gun", "table"), whom, cents, day, rid, state ("held", "denied", "again" being
## asked a second time, "in" the book, "kept", "stopped" out of your wage), on (the day it was denied)}].
var takes: Array = []
## The month's table fee: {month ("1882-07"), asked (the day he asked you to get it), word (his last asking's), n}.
var table := {}
## Harlan's purse where there's no Player to have one (the social lab's tests).
var purse: PlayerPurse = null


func _init(j: TownDeputy = null) -> void:
	job = j
	vf = j.vf if j != null else null


func _f() -> Dictionary:
	return job.d.get("fines", {})


func _t() -> Dictionary:
	return job.d.get("table", {})


func _purse() -> PlayerPurse:
	var p := job.badge._player()
	return p.purse if p != null else purse


func _hp() -> TownHappenings:
	return vf.happen


func _in(state: String, kind := "") -> Array:
	return takes.filter(func(e: Dictionary) -> bool: return e.state == state and (kind == "" or e.kind == kind or (kind == "fight" and e.kind == "gun")))


static func _sum(list: Array) -> int:
	return list.reduce(func(s: int, e: Dictionary) -> int: return s + int(e.cents), 0)


## The county's cents in your pocket, as you know it: not turned in and not given up.
func in_pocket() -> int:
	return _sum(takes.filter(func(e: Dictionary) -> bool: return e.state in ["held", "again"]))


# --- What's to be fined for -----------------------------------------------------------------------------------

## `pid` was at fists in town just now, or let a gun off (`kind` "gun").
func offence(pid: StringName, kind := "fight") -> void:
	if TownBadge.worn() and pid != &"" and not vf._person(pid).has("act"):
		(shots if kind == "gun" else offences)[pid] = vf.town_day()
		refused.erase(pid)


## Jailed for it, or paid: it's answered.
func answered(pid: StringName) -> void:
	offences.erase(pid)
	shots.erase(pid)
	refused.erase(pid)


# --- Each look --------------------------------------------------------------------------------------------

func look() -> void:
	var today := vf.town_day()
	for of: Dictionary in [offences, shots]:
		for pid: StringName in of.keys():
			if int(of[pid]) != today or (TownStrangers.is_one(pid) and vf.folk_man(pid) == null):
				answered(pid)
	var asking := not job.badge.cur.is_empty()
	for e: Dictionary in takes:
		if e.state == "again" and not asking:
			_keep(e)  # (walked off with his question in the air)
		if e.state != "denied":
			continue
		# (The table's: he's only to ask the barkeep, and does, the day after.)
		if e.kind == "table" and today > int(e.on) and vf.news != null and not _keeper_gone():
			vf.news._told(KEEPER, DOC, int(e.rid))
		if _heard(e):
			_keep(e)
	var d := Calendar.date_of(today)
	var month := "%04d-%02d" % [d.year, d.month]
	if int(d.day) <= int(_t().get("till", 7)) and String(table.get("month", "")) != month:
		table = {"month": month, "asked": -1, "word": -1, "n": 0}


func _heard(e: Dictionary) -> bool:
	return job._has(int(e.rid), &"table_paid" if e.kind == "table" else &"fined")


## He has it that you kept it: against the badge, and out of your next wage (`owe`, what's still to come back).
func _keep(e: Dictionary) -> void:
	e.state = "kept"
	e["owe"] = int(e.cents)
	job._his_own(&"kept", StringName(e.whom))
	job._note("kept", [e.whom, e.cents])


# --- What the doctor has to say ---------------------------------------------------------------------------

## (Whose, as he was told it: a fine's a fine with the wrong man's name on it.)
func _slots(e: Dictionary) -> Dictionary:
	var was := StringName(String((job.marked.get(str(int(e.rid)), {}) as Dictionary).get("whom", "")))
	var whom := vf.news.name_of(was if was != &"" else StringName(e.whom)) if vf.news != null else "him"
	return {"whom": whom, "Whom": TownDeputy._cap(whom), "sum": TownMoney.words(int(e.cents))}


## The first of the month, once: the table's five dollars to be got.
func day_lines() -> Array:
	if table.is_empty() or int(table.asked) >= 0 or not FolkDayBook.in_hours(vf.hour(), _t().get("hours", [9.0, 21.0])) or _keeper_gone() \
			or int(Calendar.date_of(vf.town_day()).day) > int(_t().get("till", 7)):
		return []
	return [job._line("deputy.table.ask", {"sum": TownMoney.words(int(_t().get("fee_c", 0)))}, {"table_asked": true})]


func _keeper_gone() -> bool:
	return vf.gone_for_good.has(KEEPER) or vf._person(KEEPER).is_empty()


## In the morning: any money taken? And the table's, once he's sent you for it.
func morning() -> Array:
	var out: Array = []
	if not _in("held", "fight").is_empty():
		if _talk():
			out.append(job._line("deputy.fines.asks", {}, {"ask": "fines"}))
		elif Calendar.is_payday(vf.town_day()):
			out.append(job._line("deputy.fines.asks.payday", {}, {"ask": "fines"}))
	if _table_due():
		out.append(job._line("deputy.table.asks", {"sum": TownMoney.words(int(_t().get("fee_c", 0)))}, {"ask": "table"}))
	return out


## Has he heard of the fighting, or of a fine for it, on a day you took one? (Else he's no cause to ask, but of a payday.)
func _talk() -> bool:
	return _in("held", "fight").any(func(e: Dictionary) -> bool: return _heard(e) or job.marked.values().any(func(x: Dictionary) -> bool:
			return x.law == "fight" and int(x.day) == int(e.day)))


func _table_due() -> bool:
	if table.is_empty() or int(table.asked) < 0 or int(table.asked) >= vf.town_day():
		return false
	return not _in("held", "table").is_empty() or (not _had() and not _keeper_gone() and int(table.n) < int(_t().get("asks", 3)))


## Has the month's been got from him?
func _had() -> bool:
	return takes.any(func(e: Dictionary) -> bool: return e.kind == "table" and int(e.day) >= int(table.asked))


## Your answer: to "any money taken?" (`what` "fines"), the table's ("table"), or asked again of one he's heard of ("again").
func answer(what: String, g: StringName) -> Array:
	match what:
		"fines":
			return _turn_in(g, "fight", "deputy.fines.in", "deputy.fines.no")
		"table":
			table.n = int(table.n) + 1
			return _turn_in(g, "table", "deputy.table.in", "deputy.table.no" if g != &"nod" else "deputy.table.none")
	var e: Dictionary = (_in("again") + [{}])[0]
	if e.is_empty():
		return []
	if g == &"nod":
		return [job._line("deputy.fines.late", _slots(e))] if _hand_over([e]) > 0 else _spent([e])
	_keep(e)
	return [job._line("deputy.fines.kept" if g != &"" else "deputy.fines.mum", _slots(e))]


## Owned to, and not there to hand over: it's owed.
func _spent(list: Array) -> Array:
	for e: Dictionary in list:
		_keep(e)
	return [job._line("deputy.fines.spent")]


func _turn_in(g: StringName, kind: String, yes: String, no: String) -> Array:
	var held := _in("held", kind)
	if g == &"nod" and not held.is_empty():
		var n := _hand_over(held)
		var out: Array = [job._line(yes, {"sum": TownMoney.words(n)})] if n > 0 else []
		return out + (_spent(_in("held", kind)) if not _in("held", kind).is_empty() else [])
	for e: Dictionary in held:
		e.state = "denied"
		e.on = vf.town_day()
	for e: Dictionary in _in("denied", kind):
		if _heard(e):  # (one's enough to be asked twice about; `look` finds the rest)
			e.state = "again"
			job._told_you(int(e.rid))
			return [job._line("deputy.fines.heard", _slots(e), {"ask": "again"})]
	return [job._line(no)]


## Out of your purse and into his book, each whole, as far as the purse goes: the cents.
func _hand_over(list: Array) -> int:
	var p := job.badge._player()
	var mine := _purse()
	var n := 0
	for e: Dictionary in list:
		if mine != null and not mine.pay(int(e.cents), &"county"):
			continue
		e.state = "in"
		n += int(e.cents)
		job._told_you(int(e.rid))
		_hp().money.county_in(int(e.cents), String(e.whom))
	if n > 0 and p != null and p.wounds != null:
		var t := "You hand over %s. You have %s." % [PlayerPurse.money(n), PlayerPurse.money(p.purse.cents)]
		p.wounds.say(t, Cues.read_s(t), false, true)
	job._note("turned_in", [n])
	return n


func said(x: Dictionary) -> void:
	if x.has("table_asked"):
		table.asked = vf.town_day()
		var p := job.badge._player()
		if p != null and p.wounds != null:
			var t := String(job.d.keys.table)
			p.wounds.say(t, Cues.read_s(t), false, true)


## What he knows you kept, and hasn't had back; `all`: with what he's heard you took and has still to ask you for.
func owing(all := false) -> int:
	return _in("kept").reduce(func(s: int, e: Dictionary) -> int: return s + int(e.get("owe", e.cents)), 0) + (_sum(_told_of()) if all else 0)


func _told_of() -> Array:
	return takes.filter(func(e: Dictionary) -> bool: return e.state in ["held", "again", "denied"] and _heard(e))


## `n` cents of it had back out of your wage, oldest first, into his book.
func stop(n: int) -> void:
	for e: Dictionary in _in("kept"):
		var c := mini(n, int(e.owe))
		if c <= 0:
			return
		n -= c
		e.owe = int(e.owe) - c
		_hp().money.county_in(c, String(e.whom))
		if int(e.owe) <= 0:
			e.state = "stopped"


## The badge going: what he's heard you took and hasn't had is set against your pay (no charge: there's no badge to lose).
func square_up() -> void:
	for e: Dictionary in _told_of():
		e.state = "kept"
		e["owe"] = int(e.cents)


# --- T: the fine, and the table's fee (TownReplies says them) -------------------------------------------------------

func replies(p: Node3D, strict := false) -> Array:
	return [GUN, FINE, TABLE].filter(func(id: String) -> bool: return not reply_now(id, p, strict).is_empty())


func reply_now(id: String, p: Node3D, strict := false) -> Dictionary:
	if not TownBadge.worn():
		return {}
	if id == TABLE:
		return _hp().replies.at_man(KEEPER, id, p, strict) if _to_collect() else {}
	for pid: StringName in (shots if id == GUN else offences):
		if refused.has(pid) or (id == FINE and shots.has(pid)) or not _open_to(pid):  # (the one fine, the graver)
			continue
		var o := _hp().replies.at_man(pid, id, p, strict)
		if not o.is_empty():
			return o
	return {}


## One of the strangers: not in the middle of it (T's the quick word then), but told to go and on his way.
func _open_to(pid: StringName) -> bool:
	return not TownStrangers.is_one(pid) or _hp().strangers.visit.get("phase", "") == "going"


func _cents(id: String) -> int:
	return int(_t().get("fee_c", 0)) if id == TABLE else int(_f().get("gun_c" if id == GUN else "fight_c", 0))


## The month's fee asked for, and not got from him yet (nor refused today).
func _to_collect() -> bool:
	return not table.is_empty() and int(table.asked) >= 0 and int(refused.get(KEEPER, -1)) != vf.town_day() and not _had()


func reply_text(id: String) -> String:
	var c := _cents(id)
	return TownScript.fill(String((job.d.get("replies", {}) as Dictionary).get(id, "")), {"sum": TownMoney.words(c)})


## Told to pay: he does, or won't, or hasn't it.
func replied(id: String, m: HumanBody, p: Node3D) -> void:
	var hp := _hp()
	var pid := m.person_id
	var is_table := id == TABLE
	var c := _cents(id)
	var ans := TownTrouble.answer_of(hp.trouble.mind_of(pid, {}), &"order", false, hp.rng.randf(), hp.trouble._wd().get("mind", {}))
	var base := "reply.table." if is_table else "reply.fine."
	var slots := {"sum": TownMoney.words(c)}
	if hp.money.has(pid) < c:
		refused[pid] = vf.town_day()
		hp._say(pid, base + "broke", &"", slots, true, p)
	elif ans in ["mouths_stays", "escalates"] and not is_table:  # (the barkeep's fee is the house's: he grumbles and pays)
		refused[pid] = vf.town_day()
		hp._say(pid, base + "wont", &"", slots, true, p)
	else:
		_take(m, p, c, "table" if is_table else ("gun" if id == GUN else "fight"))
		hp._say(pid, base + ("pays" if ans == "backs_off" else "sour"), &"", slots, true, p)
		if not is_table:
			hp.fighters.erase(String(pid))
			answered(pid)
		return
	if not is_table and not TownStrangers.is_one(pid):  # (them he takes as he would any that's leaned on somebody)
		hp.fighters[String(pid)] = {"day": vf.town_day(), "rid": 0}  # (G takes him for it, as any man who's won a fight)
	if not is_table and p is Player and (p as Player).wounds != null:
		var t := String(job.d.keys.wont)
		(p as Player).wounds.say(t, Cues.read_s(t), false, true)
	job._note("wont", [pid, id])


## `c` cents out of his pocket into yours, the county's.
func _take(m: HumanBody, p: Node3D, c: int, kind: String) -> void:
	var pid := m.person_id
	_hp().money.to_harlan(pid, c, kind + "_fee" if kind == "table" else "fine")
	var e := {"kind": kind, "whom": String(pid), "cents": c, "day": vf.town_day(), "rid": 0, "state": "held", "on": -1}
	takes.append(e)
	if vf.news != null:
		e.rid = int(vf.news.law(&"table_paid" if kind == "table" else &"fined", m, p, m.global_position).id)
	if vf.regard != null and kind != "table":
		vf.regard.saw_harlan("fined", m.global_position, p, null, [], false, m)
		vf.regard.done_to(pid, "fined_him")
	var mine := _purse()
	if mine != null:
		mine.take(c, &"county")
	var pl := p as Player
	if pl != null and pl.wounds != null and mine != null:
		var t := "%s, the county's. You have %s, %s of it the county's." % [PlayerPurse.money(c), PlayerPurse.money(mine.cents), PlayerPurse.money(in_pocket())]
		pl.wounds.say(t, Cues.read_s(t), false, true)
	if takes.size() > 40:
		takes = takes.filter(func(x: Dictionary) -> bool: return not x.state in ["in", "stopped"]) + takes.filter(func(x: Dictionary) -> bool: return x.state in ["in", "stopped"]).slice(-10)
	job._note("took", [pid, c, kind])


# --- Speech, saved, and the bridge's ------------------------------------------------------------------------------

func speech(want: String) -> bool:
	match want:
		"fine_talk":
			return not _in("held", "fight").is_empty() and _talk()
		"fine_heard":  # (one he's heard of that isn't in his book)
			return takes.any(func(e: Dictionary) -> bool: return e.state in ["denied", "again", "kept", "in"] and _heard(e))
		"table":
			return not table.is_empty() and int(table.asked) < 0
		"table_asked":
			return not table.is_empty() and int(table.asked) >= 0
		"stopping":
			return owing() > 0
	return false


func to_dict() -> Dictionary:
	return {"takes": takes.duplicate(true), "table": table.duplicate()}


func from_dict(s: Dictionary) -> void:
	takes = (s.get("takes", []) as Array).duplicate(true)
	table = (s.get("table", {}) as Dictionary).duplicate()
	offences.clear()
	shots.clear()
	refused.clear()
