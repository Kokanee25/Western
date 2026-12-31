class_name TownManners
extends RefCounted
## The manners list (#1274, DESIGN §2 pillar 6 "Everything you do gets an answer", for small deeds):
## the everyday rules of 1882 as data (config/manners.json, its `_doc` the row's fields). Sean's picture:
## a stranger parks a shopping cart behind your badly parked car: a state you left, a petty physical
## answer, found later. Each row has three parts:
## 1. **Noticed**: a state someone left or a small thing he did (a chair sat in, knocked over, mud on the
##    boards, a man's spot taken, a stare, the room's furniture broken, a round stood), seen only by a man
##    whose Senses take in the one who did it (`notices`: `sees`, or done to him); never by magic.
## 2. **Answered in proportion, by who minds it** (`minds`: the chair's owner, its regular tonight, the
##    barkeep, the man stared at), by his temper (`temper`, else his nerve) and his regard for the one who
##    did it (TownRegard's band): a line now; an act soon by his own body (MannersAct: he stands over you,
##    carries the chair back to where it stood, wipes your prints, crowds you and shoves, puts a hand on
##    the dead man's chair, sets a drink down); a change later (the next drinks dearer, the damage owed,
##    regard, the news told on).
## 3. **It sticks**: he holds it (`held`, saved with the town) for `remember_days`; a later day he says the
##    row's `later` line to whoever did it, once a day, and his regard shows as you pass.
## Whoever breaks a row gets the answer, not only Harlan: a townsman in Earl's chair gets the drifter's
## hand on it, and the drifter's word the next night. Regard, the news and the price are Harlan's (the
## town keeps them of him alone); the memory and the line are anyone's.
## It reuses what's there: TownRegard (`minded`), TownNews.bar (the row's verb), Events.deed (`rude`, whose
## pressure Relations caps at RUDE_CAP: nobody draws over a chair), the brain's lines and shows, the
## BarService for the price and the drink. Conditions are looked at every `look_s` (ValleyFolk's room
## step, in the people budget), never a frame. The decisions need no body (the social lab runs them on
## tokens, `broke`); the acts need one.

const HARLAN := "harlan"

var folk: ValleyFolk
var d: Dictionary = {}
var rows := {}
## What each man holds (saved): pid -> actor key ("harlan" or his id) -> row id -> {n, day, said (the
## day he last said its later line), left (dearer drinks left), owed (cents)}.
var held := {}
## Every answer: [row, actor, minder, answer's line id, act, said text].
var log: Array = []
## The acts going (MannersAct).
var acts: Array = []
## Harlan's blows in the house (#2206, rows `fists`, `fists_down`): the man's id -> {first (who struck first:
## "harlan" or his id), kind (his first deed at Harlan: fist | shove), t (the last blow either way, `_ran`),
## struck (Harlan's last on him), n (Harlan's blows landed), down (answered as down)}. A fight is one till
## `fight_s` pass with no blow.
var _fights := {}
## The fist and the boot: a blow at a man (never a shove: the rancher's own answer is one).
const BLOWS := [&"hit_fist", &"kick", &"kick_down"]
## Harlan in the room at the last look, and the times the barkeep's come round to him this stay.
var _in_house := false
var _out_tries := 0
var _out_t := -INF
## Barred from an earlier day (#2231): when he told you so this stay (`_ran`; under 0 not yet), and the town day you
## last paid something off it (he lets you stand in the room that day, dry).
var _told_t := -1.0
var _paid_day := -1
## What the house still owes Harlan an answer for (#2230): row id -> {at, t (`_ran`), day, incident, victim}. Tried
## each look he's in the room till the barkeep's seen to it: he was out after the doctor, or his back was turned.
var _owes := {}
## Harlan's gun out in the house (#2230, rows `gun`, `gun_out`): seconds the barkeep's had it in his sight.
var _gun_s := 0.0
## Acts whose answer's line is said by the man once he's there (Earl standing over you), not as he sees it.
const SAYS_ON_ARRIVAL := ["stand_over"]
## The last acts ended, each "who kind phase t why".
var ended: Array = []
var _look := 0.0
## Incidents live now: "row|actor" -> {n: its number, since}; answered: "row|actor|minder|n" -> true.
var _live := {}
var _answered := {}
var _acted := {}
var _newsed := {}
var _incidents := 0
## Harlan's stare: pid -> seconds this look; and whether he's turned on it this time.
var _stare := {}
var _stare_seen := {}
var _stare_said := {}
## Chairs already counted knocked or wrecked (instance id -> true) until they stand again.
var _down := {}
## Who did damage, and where, lately: [ran, actor, at].
var _damage: Array = []
## Bar spots already taken this coming (spot -> actor instance id).


func _init(f: ValleyFolk = null, data: Dictionary = {}) -> void:
	folk = f
	d = data
	for r: Dictionary in d.get("rows", []):
		rows[String(r.id)] = r
	if f != null:
		Events.deed.connect(_on_deed)
	Speech.source(&"barred", _speech_barred)
	Speech.source(&"pocket", _speech_pocket)


## A line's `barred` need (config/speech.json): is Harlan told out of the house now? "days": tomorrow too (#2231).
func _speech_barred(want: Variant, _speaker: Node, _opts: Dictionary) -> bool:
	if want is String:
		return String(want) == "days" and barred_till() > _day()
	return barred() == bool(want)


## A line's `pocket` need: has he anything on him to take ("Take whatever you want!", #2230)?
func _speech_pocket(want: Variant, speaker: Node, _opts: Dictionary) -> bool:
	return (pocket_of(speaker as HumanBody) > 0) == bool(want)


func _n(k: String, dflt: float) -> float:
	return float(d.get(k, dflt))


static func key_of(n: Node) -> String:
	if n is Player:
		return HARLAN
	if n is HumanBody:
		return String((n as HumanBody).person_id)
	return ""


func _man(pid: StringName) -> HumanBody:
	if folk == null:
		return null
	var m := folk.folk_man(pid)
	return m if m != null and is_instance_valid(m) and m.physiology.is_conscious() else null


static func _brain(m: Node) -> CivilianBrain:
	return m.get_node_or_null(^"Brain") as CivilianBrain if m != null else null


## His temper, 0 cool .. 1 hothead: the row data's `temper`, else his nerve.
func temper(pid: StringName) -> float:
	var t: Dictionary = d.get("temper", {})
	if t.has(String(pid)):
		return float(t[String(pid)])
	var p := folk._person(pid) if folk != null else {}
	return float((p.get("dials", {}) as Dictionary).get("nerve", 0.5))


## His band toward the actor: TownRegard's for Harlan; a townsman's is `wary`.
func band(pid: StringName, actor: Node) -> StringName:
	if actor is Player and folk != null and folk.regard != null:
		return folk.regard.band(pid)
	return &"wary"


func _day() -> int:
	return folk.town_day() if folk != null else 0


func _ran() -> float:
	return folk._ran if folk != null else 0.0


# --- Noticing ----------------------------------------------------------------------------------------------

## A man come round from a knock and sat where he is (FetchHelp): he minds his head, and nothing else (#2230: up off
## the boards to crowd Harlan out of his spot at the bar).
func _hurt_sat(man: HumanBody) -> bool:
	return folk != null and folk.fetch != null and folk.fetch.sitting.has(man.get_instance_id())


## Does `man` take in what `actor` did at `at`: done to him (`to_him`), or his Senses see the actor (within
## `see_m`). Never by magic.
func notices(man: HumanBody, actor: Node3D, at: Vector3, to_him := false) -> bool:
	if man == null or actor == null or man == actor or man.limp or man.rising or _hurt_sat(man):
		return false
	if to_him:
		return true
	if man.global_position.distance_to(at) > _n("see_m", 14.0):
		return false
	var b := _brain(man)
	return b != null and b.senses != null and b.senses.sees(actor)


## Who minds row `r` for this incident (`info`: owner, regular, to_him): the people its `minds` names.
func minders(r: Dictionary, actor: Node3D, info: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for w: String in r.get("minds", []):
		var ids: Array = info.get("table", []) if w == "table" else [String(info.get(w, w)) if w in ["owner", "regular"] else w]
		for id: Variant in ids:
			var pid := StringName(String(id))
			if pid == &"" or out.has(pid) or (actor is HumanBody and (actor as HumanBody).person_id == pid):
				continue
			out.append(pid)
	return out


## Row `row_id` broken by `actor` at `at` (`info`: owner, regular, chair, spot, to_him, incident). Each
## minder who notices it and hasn't answered this incident answers it. Returns those who did.
func broke(row_id: String, actor: Node3D, at: Vector3, info: Dictionary = {}) -> Array[StringName]:
	var out: Array[StringName] = []
	var r: Dictionary = rows.get(row_id, {})
	if r.is_empty() or actor == null or not is_instance_valid(actor):
		return out
	if not ValleyFolk.story_holds(r.get("if", {})):
		return out
	if actor is HumanBody and folk != null and folk._person((actor as HumanBody).person_id).has("act"):
		return out  # a scene's man (Cody, the stranger): his own scene's
	var ak := key_of(actor)
	var inc := int(info.get("incident", -1))
	if inc < 0:
		inc = _incident(row_id, ak)
	var spoke := 0
	var men: Array = []
	for pid: StringName in minders(r, actor, info):
		var man := _man(pid)
		if man == null or folk._person(pid).has("act"):
			continue
		if man.limp or not man.physiology.is_conscious():
			continue  # (down: he minds nothing; #2206, "You lost?" from the floor with a concussion)
		var b := _brain(man)
		if b == null or b.held and not b.has_meta(&"manners"):
			continue  # a scene has him
		if folk.state.get(pid, &"in") in [&"coming", &"going"]:
			continue  # (walking in or out: he minds it once he's here)
		if folk.happen != null and folk.happen.tomorrow.come_over(pid):
			continue  # (he's come over to say something bigger: #2256, shoved for his place at the bar in the middle of it)
		var done_to := bool(info.get("to_him", false)) and (String(info.get("owner", "")) == String(pid) or (info.get("table", []) as Array).has(String(pid)))
		if not notices(man, actor, at, done_to):
			continue
		var k := "%s|%s|%s|%d" % [row_id, ak, pid, inc]
		if _answered.has(k):
			continue
		_answered[k] = true
		var n := _keep(pid, ak, row_id)
		var who := "owner" if String(info.get("owner", info.get("regular", ""))) == String(pid) else "other"
		var a := answer_for(r, pid, actor, who, n, bool(info.get("late", false)))
		var text := ""
		if spoke < int(r.get("speak", 1)) and String(a.get("line", "")) != "" and String(a.get("act", "")) in SAYS_ON_ARRIVAL:
			pass  # (his act says it, there: MannersAct)
		elif spoke < int(r.get("speak", 1)) and String(a.get("line", "")) != "":
			text = _say_later(man, String(a.line), actor, spoke, {}, float(a.get("say_s", -1.0)))
			if text != "":
				spoke += 1
		_later_effects(r, a, pid, man, actor, at)
		var ik := "%s|%s|%d" % [row_id, ak, inc]
		if String(a.get("act", "")) != "" and b != null and not b.held and (a.act in ["look", "turn"] or not _acted.has(ik)):
			if not a.act in ["look", "turn"]:
				_acted[ik] = true  # (one man's act an incident: one carries the chair back)
			start_act(String(a.act), man, actor, r, a, info)
		if String(a.get("act", "")) in SAYS_ON_ARRIVAL and text == "" and spoke < int(r.get("speak", 1)) \
				and not acts.any(func(x: MannersAct) -> bool: return x.man == man):
			text = _say_later(man, String(a.get("line", "")), actor, spoke)  # (no act to say it there: now)
			if text != "":
				spoke += 1
		log.append([row_id, ak, String(pid), String(a.get("line", "")), String(a.get("act", "")), text])
		out.append(pid)
		men.append(man)
	# The news: one record an incident, held by the men who minded it (and whoever else saw Harlan).
	var nk := "%s|%s|%d" % [row_id, ak, inc]
	if actor is Player and bool(r.get("news", false)) and folk.news != null and not men.is_empty() and not _newsed.has(nk):
		_newsed[nk] = true
		folk.news.bar(StringName(row_id), men, at)
	return out


func _incident(row_id: String, ak: String) -> int:
	var lk := row_id + "|" + ak
	if not _live.has(lk) or _ran() - float(_live[lk].seen) > _n("again_s", 90.0):
		_incidents += 1
		_live[lk] = {"n": _incidents, "since": _ran(), "seen": _ran()}
	_live[lk].seen = _ran()
	return int(_live[lk].n)


## The first of row `r`'s answers that fits `pid` (who: owner | other; hot; band; n).
## (`late`: he comes to it only now, #2230: the answers marked `late` are for that, the rest for then.)
func answer_for(r: Dictionary, pid: StringName, actor: Node, who: String, n: int, late := false) -> Dictionary:
	var hot := temper(pid) >= _n("hot_at", 0.6)
	var bd := band(pid, actor)
	for a: Dictionary in r.get("answers", []):
		if a.has("who") and String(a.who) != who:
			continue
		if a.has("hot") and bool(a.hot) != hot:
			continue
		if a.has("band") and not (a.band as Array).has(String(bd)):
			continue
		if a.has("n") and n < int(a.n):
			continue
		if a.has("late") and bool(a.late) != late:
			continue
		return a
	return {}


## He holds it: the nth time this actor's done it to him. Returns n.
func _keep(pid: StringName, ak: String, row_id: String) -> int:
	var mine: Dictionary = held.get(String(pid), {})
	held[String(pid)] = mine
	var his: Dictionary = mine.get(ak, {})
	mine[ak] = his
	var e: Dictionary = his.get(row_id, {"n": 0, "day": _day(), "said": _day()})
	his[row_id] = e
	e.n = int(e.n) + 1
	e.day = _day()
	e.said = _day()  # (today's answer is today's: the later line from tomorrow)
	return int(e.n)


## Does `pid` hold `row_id` against `ak` (within remember_days)?
func holds(pid: StringName, ak: String, row_id: String) -> Dictionary:
	var e: Dictionary = (((held.get(String(pid), {}) as Dictionary).get(ak, {})) as Dictionary).get(row_id, {})
	if e.is_empty() or _day() - int(e.day) > int(_n("remember_days", 3.0)):
		return {}
	return e


## Regard, the rude deed, the news and the price: what's left of it after.
func _later_effects(r: Dictionary, a: Dictionary, pid: StringName, man: HumanBody, actor: Node3D, at: Vector3) -> void:
	if actor is Player and folk.regard != null and String(r.get("regard", "")) != "":
		folk.regard.minded(pid, String(r.regard))
	if not bool(r.get("kind", false)):
		Events.deed.emit(actor, &"rude", man, at)
	if actor is Player:
		var e := holds(pid, HARLAN, String(r.id))
		if int(a.get("price", 0)) > 0:
			e["price"] = int(a.price)
			e["left"] = int(_n("price_drinks", 2.0))
		if int(a.get("owed", 0)) > 0:
			e["owed"] = int(e.get("owed", 0)) + int(a.owed)
		if bool(a.get("bar", false)):
			# (Told out of the house: nothing poured for `barred_days` town days, today the first, #2231.)
			e["barred"] = _day()
			e["until"] = maxi(int(e.get("until", -1)), _day() + maxi(1, int(a.get("barred_days", 1))) - 1)


## A line said `say_s` on (and a beat more for a second man), to `actor`; the text ("" if none).
## (`after`: the answer's own `say_s`, a second beat after another line of his.)
func _say_later(man: HumanBody, id: String, actor: Node3D, nth: int, slots: Dictionary = {}, after := -1.0) -> String:
	var seed := TownScript.seed_of(String(man.person_id), "%s:%d" % [id, _day()])
	var text := TownScript.pick([id], seed, slots)
	if folk.barks != null:  # nobody hears the same words twice in a town day (#1426): the next wording, else none
		text = folk.barks.words_said(String(man.person_id), id, seed, folk.town_day(), slots)
	if text == "":
		return ""
	# (Not over his own last words: "You break it, you pay for it!" lost "He's down, damn you! Get out", #2230.)
	var wait := maxf(after if after >= 0.0 else _n("say_s", 0.8), Speech.left_s(man) + 0.2)
	folk._later.append([_ran() + wait + 1.2 * nth, man, text, null, 0.0,
			{"tier": Speech.Tier.PLAYER, "key": id, "to": actor}])
	folk.heard.append([String(man.person_id), id, text])
	return text


func start_act(kind: String, man: HumanBody, actor: Node3D, r: Dictionary, a: Dictionary, info: Dictionary) -> void:
	for x: MannersAct in acts:
		if x.man == man:
			return  # one at a time
	if kind == "look":
		var b := _brain(man)
		if b != null and not b.held and b.bit.is_empty():  # (not over a bit in hand: a glass taken up)
			b.show_look(actor.global_position, actor, 4.0)
		return
	if kind == "turn":
		var b := _brain(man)
		if b != null and not b.held and b.bit.is_empty():
			b.show_regard(&"turn", actor)
		return
	var act := MannersAct.new(self, kind, man, actor, r, a, info)
	if act.ok:
		acts.append(act)
		if kind == "put_out" and actor is Player:
			_out_tries += 1


# --- Blows in the house (#2206) ----------------------------------------------------------------------------

## Is Harlan told out of the house (the barkeep's `bar` answer, for its `barred_days`)?
func barred() -> bool:
	return barred_till() >= _day()


## The last town day the house won't serve him, by the longest of what he's told out for; -1 for none.
func barred_till() -> int:
	var last := -1
	var mine: Dictionary = (held.get(String(BarService.BARKEEP), {}) as Dictionary).get(HARLAN, {})
	for row_id: String in mine:
		var e: Dictionary = mine[row_id]
		last = maxi(last, int(e.get("until", e.get("barred", -1))))  # (a save from before #2231: that day only)
	return last


## Told out this very day? Then there's no talking him round till tomorrow.
func told_out_today() -> bool:
	var mine: Dictionary = (held.get(String(BarService.BARKEEP), {}) as Dictionary).get(HARLAN, {})
	return mine.values().any(func(e: Dictionary) -> bool: return int(e.get("barred", -1)) == _day())


## Barred since an earlier day: he'll take a round for the house, or what's owed for damage, off it (BarService).
func may_shorten() -> bool:
	return barred() and not told_out_today()


## Is he in no mood to stand Harlan a drink: barred, or bought his way back in only today (two rounds make the barkeep
## warm, and he set one down "on the house" seconds after letting him back)?
func no_favours() -> bool:
	return barred() or _paid_day == _day()


## `days` off the ban, for something paid today. True if that's the end of it.
func shorten(days: int) -> bool:
	_paid_day = _day()
	var mine: Dictionary = (held.get(String(BarService.BARKEEP), {}) as Dictionary).get(HARLAN, {})
	for row_id: String in mine:
		var e: Dictionary = mine[row_id]
		if int(e.get("until", -1)) >= _day():
			e.until = int(e.until) - days
			e["said"] = _day()  # (what he says to being paid is today's word on it: not "No trouble tonight" on top)
	return not barred()


## He's told you so already this stay, at the bar: not again as he sees you in.
func told_barred() -> void:
	if _told_t < 0.0:
		_told_t = _ran()


## His line to a barred man: the one that names the day he can come back while there's more than today of it, else
## tonight's. (`back` as you come in, `bar` as you ask for a drink.)
func barred_line(what: String) -> String:
	return ("manners.barred.days." if barred_till() > _day() else "manners.barred.") + what


## The slot those lines fill: the weekday he'll serve you again.
func barred_slots() -> Dictionary:
	return {"day": Calendar.weekday_name(barred_till() + 1)}


## The most town days any of row `row_id`'s answers bars him for.
func _ban_days(row_id: String) -> int:
	var n := 0
	for a: Dictionary in (rows.get(row_id, {}) as Dictionary).get("answers", []):
		if bool(a.get("bar", false)):
			n = maxi(n, int(a.get("barred_days", 1)))
	return n


## The fight between Harlan and `pid` (made, or begun again after `fight_s` quiet), `first` whoever struck now.
func _fight(pid: String, first: String, kind: String) -> Dictionary:
	var f: Dictionary = _fights.get(pid, {})
	if f.is_empty() or _ran() - float(f.t) > _n("fight_s", 30.0):
		f = {"first": first, "kind": kind, "n": 0}
		_fights[pid] = f
	f["t"] = _ran()
	return f


## Harlan's fist or boot on `man` in the saloon's room: the house's row (`fists`), unless the man went for him
## first; `out_blows` of them in one fight he started is a graver row's (`fists_more`), as a man down is (`fists_down`).
func _blow(p: Player, man: HumanBody, at: Vector3) -> void:
	var f := _fight(String(man.person_id), HARLAN, "fist")
	f["struck"] = _ran()
	f["n"] = int(f.n) + 1
	if TownStrangers.is_one(man.person_id) and folk.happen != null and folk.happen.strangers._leaned(man.person_id):
		f["first"] = String(man.person_id)  # (he'd been at the house's people: the house doesn't mind who stops him, #2286)
	if String(f.first) != HARLAN:
		return  # (he struck first: hitting back isn't the house's quarrel with you)
	broke("fists", p, at)
	if int(f.n) >= int(_n("out_blows", 4.0)) and not f.get("more", false):
		f["more"] = true
		broke("fists_more", p, at)


## Each look: a man Harlan struck within `down_s` who's down from it (laid out, or on the boards) is the graver
## row's, unless he came at Harlan with his fists first (a shove first is no leave to beat him down).
func _look_struck(harlan: Player) -> void:
	if harlan == null or _fights.is_empty():
		return
	for pid: String in _fights.keys():
		var f: Dictionary = _fights[pid]
		if _ran() - float(f.t) > _n("fight_s", 30.0):
			_fights.erase(pid)
			continue
		if f.get("down", false) or not f.has("struck") or _ran() - float(f.struck) > _n("down_s", 4.0):
			continue
		if String(f.first) != HARLAN and String(f.kind) == "fist":
			continue
		# (His body, awake or not: by `_man`, the awake's, a man knocked out cold was never answered for, #2230.)
		var man := folk.folk_man(StringName(pid))
		if man != null and (man.limp or not man.physiology.is_conscious()):
			f["down"] = true
			_owe("fists_down", man)


## The house owes Harlan `row_id`'s answer for what he did to `man`: answered now if the barkeep can, else as soon
## as he's back and sees him (`_look_owed`), today.
func _owe(row_id: String, man: HumanBody) -> void:
	if _owes.has(row_id):
		return
	_incidents += 1
	_owes[row_id] = {"at": man.global_position, "t": _ran(), "day": _day(), "incident": _incidents}


## Does `pid` owe Harlan an answer for a man he's laid out, with Harlan there to be told (#2230)? Then that's first:
## he doesn't run for the doctor (FetchHelp.claim) till he's seen to it, or `owe_first_s` have gone.
func answers_first(pid: StringName) -> bool:
	if pid != BarService.BARKEEP or folk == null:
		return false
	if acts.any(func(x: MannersAct) -> bool: return x.kind == "put_out" and x.actor is Player):
		return true
	for row_id: String in _owes:
		if _ran() - float(_owes[row_id].t) < _n("owe_first_s", 6.0):
			return true
	return false


## Your gun on the barkeep this moment: he says nothing of it till it's off him.
func _covered(harlan: Player) -> bool:
	var b := _brain(_man(BarService.BARKEEP))
	return b != null and b.gives_up_to(harlan)


func _look_owed(harlan: Player) -> void:
	if _owes.is_empty() or harlan == null or folk.room == null or not folk.room.inside(harlan.global_position) or _covered(harlan):
		return
	for row_id: String in _owes.keys():
		var o: Dictionary = _owes[row_id]
		if int(o.day) != _day() or barred_till() >= _day() + _ban_days(row_id) - 1:
			_owes.erase(row_id)  # (another day; or told out already, for as long as this or longer)
			continue
		# Seen where Harlan is now, if he's moved off from it.
		var late := _ran() - float(o.t) > _n("late_s", 20.0)
		if not broke(row_id, harlan, harlan.global_position if late else o.at as Vector3, {"incident": int(o.incident), "late": late}).is_empty():
			_owes.erase(row_id)


## A man Harlan shot in the room for no reason the barkeep knows of (#2292, played blind: two shot dead, and he walked back
## in to "That's three, Jory"): told out for it the first time he's seen with no gun on the barkeep, that night or a later
## one, by what the barkeep has of it (TownNews). Not a stranger, nor a story's man.
func _look_shot(harlan: Player) -> void:
	if harlan == null or folk.room == null or not folk.room.inside(harlan.global_position) or _covered(harlan):
		return
	answer_shots(harlan)


func answer_shots(harlan: Node3D) -> void:
	if folk.news == null:
		return
	for rid: int in (folk.news.versions.get(BarService.BARKEEP, {}) as Dictionary):
		var v := folk.news.version_of(BarService.BARKEEP, rid)
		if v.who != HARLAN or not TownNews.has_shot(v) or v.whom == &"" or v.whom == BarService.BARKEEP or TownStrangers.is_one(v.whom):
			continue
		var r := folk.news.record(rid)
		if r.is_empty() or r.story or not r.at is Vector3 or (folk.room != null and not folk.room.inside(r.at)) or folk.news.had_cause(BarService.BARKEEP, rid):
			continue
		var e: Dictionary = (((held.get(String(BarService.BARKEEP), {}) as Dictionary).get(HARLAN, {})) as Dictionary).get("shot", {})
		if int(e.get("rid", 0)) >= rid or acts.any(func(x: MannersAct) -> bool: return x.kind == "put_out"):
			continue
		if not broke("shot", harlan, harlan.global_position, {"incident": 100000 + rid}).is_empty():
			(((held[String(BarService.BARKEEP)] as Dictionary)[HARLAN] as Dictionary)["shot"] as Dictionary)["rid"] = folk.news.records.size()
			return


# --- A gun out in the house (#2230) ------------------------------------------------------------------------------

## Is Harlan's gun out for the law's work, or a quarrel's: a crime's window open by him, a bound man, a fight, a
## theft or a man who won't go in hand (TownHappenings)? The house lets that be. Strangers in and only drinking
## (#2279) are no trouble yet.
func _gun_has_cause(harlan: Player) -> bool:
	if folk.law != null and (folk.law._crime_near(harlan) or folk.law.bound_in_reach(harlan) != null):
		return true
	if folk.happen == null:
		return false
	if folk.happen.strangers.rough.hot():
		return true
	return folk.happen.running.any(func(h: Dictionary) -> bool:
		return not (h.kind == "strangers" and h.phase == "drink") and h.get("at") is Vector3 and (h.at as Vector3).distance_to(harlan.global_position) <= _n("gun_cause_m", 10.0))


## Each look: his gun out in the house, seen by the barkeep. `gun_warn_s` of it and he's told once more to put it up
## (after the room's own "Put that up or get out"); `gun_s` and he's told out for the night, as for a fight.
func _look_gun(harlan: Player) -> void:
	var out := harlan != null and folk.room != null and folk.room.inside(harlan.global_position) \
			and harlan.drink != null and harlan.drink.gun_out()
	if not out:
		_gun_s = 0.0
		return
	if barred() or _gun_has_cause(harlan) or _covered(harlan):
		return
	var man := _man(BarService.BARKEEP)
	if man == null or not notices(man, harlan, harlan.global_position):
		return
	var was := _gun_s
	_gun_s += _n("look_s", 0.5)
	if was < _n("gun_warn_s", 4.0) and _gun_s >= _n("gun_warn_s", 4.0):
		broke("gun", harlan, harlan.global_position)
	elif _gun_s >= _n("gun_s", 10.0):
		broke("gun_out", harlan, harlan.global_position)


# --- Held up (#2230): "Take whatever you want!" ----------------------------------------------------------------------

## What a townsman has on him (TownMoney): cents, 0 for one it doesn't count (a scene's man, a stranger).
func pocket_of(man: HumanBody) -> int:
	if man == null or folk == null or folk.happen == null or folk.happen.money == null or folk.folk_man(man.person_id) != man \
			or folk._person(man.person_id).has("act"):
		return 0
	return folk.happen.money.has(man.person_id)


## The man Harlan has at gunpoint with his hands up, in reach, with money on him; or null.
func held_up(p: Player) -> HumanBody:
	if p == null or p.drink == null or not p.drink.gun_out() or not p.input_enabled:
		return null
	for pid: StringName in folk.people:
		var man := folk.folk_man(pid)
		if man == null or man.limp or man.global_position.distance_to(p.global_position) > _n("rob_m", 2.0):
			continue
		var b := _brain(man)
		if b != null and not b.held and b.gives_up_to(p) and pocket_of(man) > 0:
			return man
	return null


## E at him: what he has is yours, and everyone who sees it keeps it. The cents taken.
func rob(p: Player) -> int:
	var man := held_up(p)
	if man == null or p.purse == null:
		return 0
	var c := folk.happen.money.taken(man.person_id)
	p.purse.take(c, &"robbed")
	if p.wounds != null:
		p.wounds.say("You take what he has: %s. You have %s." % [PlayerPurse.money(c), PlayerPurse.money(p.purse.cents)], 3.0)
	log.append(["robbed", HARLAN, String(man.person_id), "", "", str(c)])
	if folk.news != null:
		# (Grave: all the town has it by morning, the doctor with them, and it's a charge against the badge.)
		folk.news.law(&"robbed", man, p, man.global_position, {"grave": true})
	if folk.regard != null:
		folk.regard.saw_harlan("robbed", man.global_position, p, man)
	_say_later(man, "manners.robbed.him", p, 0)
	if folk.room != null and folk.room.inside(man.global_position, 0.5):
		_owe("robbed", man)
	return c


## Each tick: the prompt while a man's hands are up to you, and E.
func _rob_step(harlan: Player) -> void:
	var man := held_up(harlan)
	if man == null:
		return
	harlan.wounds.hint("E: take what he has (%s)" % PlayerPurse.money(pocket_of(man)), 0.4)
	if Input.is_action_just_pressed(&"interact"):
		rob(harlan)


## Out cold on the floor himself (TryBrawl's `_put_down`, #2231)?
static func floored(p: Player) -> bool:
	return p != null and p.wounds != null and not p.wounds.physiology.is_conscious()


## Each look: told out and still in the room (or back in it), the barkeep comes round to him (`put_out`),
## `out_tries` times a stay, `out_again_s` apart; after, he's only refused. Barred since an earlier day (#2231), he's
## told so once he's seen, and has `barred_stay_s` to say his piece at the bar (`shorten`) before he's put out; not
## at all the day he's paid something. A story's scene in the room is let be.
func _look_barred(harlan: Player) -> void:
	var inside := harlan != null and folk.room != null and folk.room.inside(harlan.global_position)
	var came_in := inside and not _in_house
	_in_house = inside
	if not inside:
		_out_tries = 0
		_told_t = -1.0
		return
	if not barred() or folk._story_on(true) or floored(harlan) or _covered(harlan) or acts.any(func(x: MannersAct) -> bool: return x.kind == "put_out"):
		return
	if _out_tries >= int(_n("out_tries", 2.0)) or _ran() - _out_t < _n("out_again_s", 20.0):
		return
	var man := _man(BarService.BARKEEP)
	if man == null or not man.physiology.is_conscious() or man.limp or not notices(man, harlan, harlan.global_position):
		return
	if not told_out_today():
		if _told_t < 0.0:
			_told_t = _ran()
			_say_later(man, barred_line("back"), harlan, 0, barred_slots())
		if _paid_day == _day() or _ran() - _told_t < _n("barred_stay_s", 30.0):
			return
	if came_in or _out_tries > 0:
		_say_later(man, barred_line("back"), harlan, 0, barred_slots())
	start_act("put_out", man, harlan, rows.get("fists", {}), {}, {})


# --- The price (BarService) --------------------------------------------------------------------------------

## What Harlan pays on top of his next drink (the barkeep's dearer drinks, the damage owed): cents.
func surcharge() -> int:
	var c := 0
	var mine: Dictionary = (held.get(String(BarService.BARKEEP), {}) as Dictionary).get(HARLAN, {})
	for row_id: String in mine:
		var e: Dictionary = mine[row_id]
		if int(e.get("left", 0)) > 0:
			c += int(e.get("price", 0))
		c += int(e.get("owed", 0))
	return c


## Of the surcharge, what's owed for damage (cents; the rest is dearer drinks): its words are `manners.owed`.
func owed() -> int:
	var c := 0
	var mine: Dictionary = (held.get(String(BarService.BARKEEP), {}) as Dictionary).get(HARLAN, {})
	for row_id: String in mine:
		c += int((mine[row_id] as Dictionary).get("owed", 0))
	return c


## A drink bought at the surcharge: a dearer drink used up; anything owed paid.
func paid() -> void:
	var mine: Dictionary = (held.get(String(BarService.BARKEEP), {}) as Dictionary).get(HARLAN, {})
	for row_id: String in mine:
		var e: Dictionary = mine[row_id]
		if int(e.get("left", 0)) > 0:
			e.left = int(e.left) - 1
	settle()


## What's owed for damage paid (the `paid` regard).
func settle() -> void:
	var mine: Dictionary = (held.get(String(BarService.BARKEEP), {}) as Dictionary).get(HARLAN, {})
	for row_id: String in mine:
		var e: Dictionary = mine[row_id]
		if int(e.get("owed", 0)) > 0:
			e.owed = 0
			e["paid"] = true
			var pr := String((rows.get(row_id, {}) as Dictionary).get("paid", ""))
			if pr != "" and folk.regard != null:
				folk.regard.minded(BarService.BARKEEP, pr)


# --- Each look -----------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	for x: MannersAct in acts.duplicate():
		if not x.step(delta):
			acts.erase(x)
			if x.kind == "put_out":
				_out_t = _ran()
			ended.append(x.describe() + " " + x.why)
			if ended.size() > 20:
				ended.pop_front()
	if folk == null:
		return
	var harlan := folk.get_tree().get_first_node_in_group(&"player") as Player if folk.is_inside_tree() else null
	if harlan != null and harlan.drink != null and harlan.drink.gun_out():
		_rob_step(harlan)
	_look -= delta
	if _look > 0.0:
		return
	_look = _n("look_s", 0.5)
	_look_chairs()
	_look_spots(harlan)
	_look_tracked(harlan)
	_look_stare()
	_look_struck(harlan)
	_look_owed(harlan)
	_look_shot(harlan)
	_look_gun(harlan)
	_look_barred(harlan)
	look_later(harlan)


## Someone in a chair a row's about (`sit`), and chairs knocked over or broken.
func _look_chairs() -> void:
	for row_id: String in rows:
		var r: Dictionary = rows[row_id]
		if String(r.on) == "sit":
			var chair := folk.props.get("chair_" + String(r.chair)) as KitProp
			if chair == null or not is_instance_valid(chair) or chair.loose:
				continue
			var s: Node = chair.seated
			var owner := String(r.get("owner", ""))
			if s == null or not is_instance_valid(s) or (s is HumanBody and String((s as HumanBody).person_id) == owner):
				continue
			if s is HumanBody and _booked_in(s as HumanBody, String(r.chair)):
				continue  # his own day sits him there (#1427: the loudmouth in Earl's chair once Earl's buried)
			broke(row_id, s as Node3D, chair.global_position, {"owner": owner, "chair": chair})
		elif String(r.on) == "knocked":
			for c: String in r.get("chairs", []):
				var chair := folk.props.get("chair_" + c) as KitProp
				if chair == null or not is_instance_valid(chair):
					continue
				var id := chair.get_instance_id()
				if not chair.loose:
					_down.erase(id)
					if not chair.has_meta(&"home"):
						chair.set_meta(&"home", chair.global_transform)  # where it stands: where it goes back to
					continue
				if _down.has(id):
					continue
				_down[id] = true
				var at := _rubble_at(chair)
				var by := _who_did(at)
				if by == null:
					continue
				# (Gone loose, every member's `broken`, dropped as rubble; snapped is a real break: Structure._snap.)
				var whole := chair.get_members().all(func(m: StructureMember) -> bool: return not m.has_meta(&"snapped"))
				var info := {"chair": chair, "regular": String(_regular(c)), "home": chair.get_meta(&"home", chair.global_transform),
						"table": _table_men()}
				broke("chair_knocked" if whole else "wreck", by, at, info)


## His day's block now has him in that card chair (its spot's `chair`).
func _booked_in(man: HumanBody, chair: String) -> bool:
	if folk == null or folk.daybook == null:
		return false
	var p := folk._person(man.person_id)
	if p.is_empty():
		return false
	var at := String(folk.block_now(p, folk.daybook.hour()).get("at", ""))
	var sp := folk.roster.spot(at) if at != "" and folk.roster != null else {}
	return not sp.is_empty() and String(sp.get("chair", "")) == chair


## Where a loose chair's pieces lie (its biggest), else where it stood.
static func _rubble_at(chair: KitProp) -> Vector3:
	var best: RigidBody3D = null
	for rb: Variant in chair.rubble:
		if is_instance_valid(rb) and rb is RigidBody3D and (best == null or (rb as RigidBody3D).mass > best.mass):
			best = rb
	return best.global_position if best != null else chair.global_position


## Who knocked it: the last one to do damage within 2 m in the last few seconds, else the nearest person.
func _who_did(at: Vector3) -> Node3D:
	for i in range(_damage.size() - 1, -1, -1):
		var x: Array = _damage[i]
		if _ran() - float(x[0]) < 4.0 and is_instance_valid(x[1]) and (x[2] as Vector3).distance_to(at) < 2.5:
			return x[1] as Node3D
	var best: Node3D = null
	var best_d := 2.0
	for n: Node in folk.get_tree().get_nodes_in_group(&"people") + folk.get_tree().get_nodes_in_group(&"player"):
		var n3 := n as Node3D
		if n3 == null or n3 is HumanBody and not (n3 as HumanBody).physiology.is_conscious():
			continue
		var dd := n3.global_position.distance_to(at)
		if dd < best_d:
			best_d = dd
			best = n3
	return best


## The men sat at the card table now (its chairs' seated townsmen).
func _table_men() -> Array:
	var out: Array = []
	for c: String in ["n", "e", "s", "w"]:
		var ch := folk.props.get("chair_" + c) as KitProp
		if ch != null and is_instance_valid(ch) and ch.seated is HumanBody:
			out.append(String((ch.seated as HumanBody).person_id))
	return out


## The man whose chair it is tonight: whoever's day has him at `card_<c>` now; else nobody.
func _regular(c: String) -> StringName:
	for pid: StringName in folk.people:
		var b := folk.block_now(folk._person(pid), folk.daybook.hour())
		if String(b.get("at", "")) == "card_" + c:
			return pid
	return &""


func _on_deed(actor: Node, kind: StringName, target: Node, at: Vector3) -> void:
	if not is_instance_valid(folk):
		if Events.deed.is_connected(_on_deed):
			Events.deed.disconnect(_on_deed)  # (its valley gone: a test's, freed)
		return
	if kind in BLOWS and actor is Player and target is HumanBody and folk.room != null \
			and folk.room.inside((target as Node3D).global_position, 0.5) and not SceneHold.answers_for(kind, target):
		_blow(actor as Player, target as HumanBody, at)
	elif kind in [&"hit_fist", &"shove", &"kick"] and actor is HumanBody and target is Player:
		_fight(String((actor as HumanBody).person_id), String((actor as HumanBody).person_id), "fist" if kind == &"hit_fist" else "shove")
	if kind in [&"damage", &"kick", &"shove"] and actor is Node3D:
		_damage.append([_ran(), actor, at])
		if _damage.size() > 16:
			_damage.pop_front()
	elif kind == &"stare" and actor is Player and target is HumanBody:
		var pid := String((target as HumanBody).person_id)
		if folk.room == null or not folk.room.inside((actor as Player).global_position) or not folk.room.inside((target as Node3D).global_position):
			return  # (a room's manner: on the street, facing a man to talk to him is no stare; #1484's street run)
		if pid == String(BarService.BARKEEP):
			return  # (in his room, every man looks at him to be served: no stare; #1484's street run had him ask "You lost?" four times)
		_stare[pid] = float(_stare.get(pid, 0.0)) + PlayerDeeds.EVERY


## Harlan's stares: `stare_s` on one man (sent every PlayerDeeds.EVERY while it lasts) is a row; on past
## `stare_turn_s` more, he turns his shoulder. Looked off (no more stare since the last look), it's over.
func _look_stare() -> void:
	var harlan := folk.get_tree().get_first_node_in_group(&"player") as Node3D
	for pid: String in _stare.keys():
		var s := float(_stare[pid])
		if s <= float(_stare_seen.get(pid, -1.0)) or harlan == null:
			_stare.erase(pid)
			_stare_seen.erase(pid)
			_stare_said.erase(pid)
			continue
		_stare_seen[pid] = s
		var man := _man(StringName(pid))
		if man == null:
			continue
		if s >= _n("stare_s", 3.0) and not _stare_said.has(pid):
			# (Not seen yet, his back to you: tried again each look while the stare lasts, till he turns.)
			if not broke("stare", harlan, harlan.global_position, {"owner": pid}).is_empty():
				_stare_said[pid] = s
		elif _stare_said.has(pid) and float(_stare_said[pid]) > 0.0 and s >= float(_stare_said[pid]) + _n("stare_turn_s", 3.0):
			_stare_said[pid] = -1.0
			var b := _brain(man)
			if b != null and not b.held and b.bit.is_empty() and b.senses != null and b.senses.sees(harlan):
				b.show_regard(&"turn", harlan)


## Someone stood in a man's spot at the bar when he comes to it.
func _look_spots(harlan: Player) -> void:
	for row_id: String in rows:
		var r: Dictionary = rows[row_id]
		if String(r.on) != "spot":
			continue
		var spots: Dictionary = r.get("spots", {})
		for sp: String in spots:
			var owner := StringName(String(spots[sp]))
			var man := _man(owner)
			var spot := folk.roster.spot(sp)
			if man == null or spot.is_empty() or String(folk.block_now(folk._person(owner), folk.daybook.hour()).get("at", "")) != sp:
				continue
			var pf: Array = folk.roster.spot_point(spot)
			var at: Vector3 = pf[0]
			var d := man.global_position.distance_to(at)
			if d > 5.0:
				continue
			var in_it := _standing_at(at, man, harlan)
			# In it himself (within 0.5 m and nearer it than the other): nothing to mind. Not the
			# 0.5 m alone: he's "in" within 1 m (FolkDayBook), so a man held off his spot by you
			# (0.3-0.4 m) was minded only if both looks fell in the 0.3 s he took from 1 m to 0.5 m
			# (#1604: a few ticks later on his way and the rancher never crowded you).
			if in_it == null or (d < 0.5 and d <= in_it.global_position.distance_to(at)):
				continue
			broke(row_id, in_it, at, {"owner": String(owner), "spot": at, "faces": pf[1]})


func _standing_at(at: Vector3, not_him: Node3D, harlan: Player) -> Node3D:
	var cands: Array = folk.people.values()
	if harlan != null:
		cands.append(harlan)
	for n: Variant in cands:
		var n3 := n as Node3D
		if n3 == null or not is_instance_valid(n3) or n3 == not_him:
			continue
		var f := n3.global_position - at
		if Vector2(f.x, f.z).length() < 0.45 and absf(f.y) < 0.8:
			return n3
	return null


## Mud on the room's boards: boots carrying `tracked_g` grams or more, `tracked_mud` of it wet mud (the
## street's dust is everyone's: not a manner), Harlan's or a man's, seen by the barkeep. (The valley's street
## is dry today, FloorMarksTuning.street_wet 0: the row waits for a wet one.)
func _look_tracked(harlan: Player) -> void:
	if folk.room == null or not rows.has("tracked"):
		return
	var marks := FloorMarks.find(folk.get_tree())
	if marks == null:
		return
	var walkers: Array = []
	if harlan != null:
		walkers.append(harlan)
	for pid: StringName in folk.room.ins:
		var m := _man(pid)
		if m != null:
			walkers.append(m)
	for w: Node3D in walkers:
		if not folk.room.inside(w.global_position):
			continue
		if marks.boots_of(w) >= _n("tracked_g", 3.0) and marks.mud_of(w) >= _n("tracked_mud", 0.5):
			broke("tracked", w, w.global_position, {})


## A later day: a man who holds a row against someone near him says its later line, once a day; the
## barkeep's kindness is a drink set down.
func look_later(harlan: Player) -> void:
	var today := _day()
	if harlan != null and str(StoryState.get_fact("nolaw.carried_earl", "")) == "yes" and not StoryState.has_fact("manners.kind_carried"):
		StoryState.set_fact("manners.kind_carried", true, today)  # (once: kept with the story)
		kindness(harlan, "carried_earl")
	for pid: String in held:
		var man := _man(StringName(pid))
		if man == null:
			continue
		if folk.state.get(StringName(pid)) == &"act":
			continue  # (a scene's man, #1879: the rancher's grudge over a place at the bar, said at the sheriff's grave)
		var b := _brain(man)
		if b == null or b.held or not b.may_speak() or b.mood != CivilianBrain.Mood.CALM:
			continue
		for ak: String in held[pid]:
			var him: Node3D = harlan if ak == HARLAN else _man(StringName(ak))
			if him == null or man.global_position.distance_to(him.global_position) > _n("later_m", 6.0):
				continue
			if ak == HARLAN and pid == String(BarService.BARKEEP) and barred():
				continue  # (barred: "No trouble tonight" and the glass owed you wait till you're let back in, #2231)
			for row_id: String in (held[pid][ak] as Dictionary):
				var e := holds(StringName(pid), ak, row_id)
				if e.is_empty() or int(e.get("said", -1)) >= today or int(e.day) >= today:
					continue
				var r: Dictionary = rows.get(row_id, {})
				if bool(r.get("kind", false)):
					if ak != HARLAN or folk.service == null or not folk.service.at_bar(harlan) or folk.service.barkeep() != man:
						continue
					if bool(e.get("given", false)):
						continue
				if not notices(man, him, him.global_position):
					continue
				e.said = today
				for other: String in held[pid][ak]:  # (two rows with the one line, a man hit and a man down: said once)
					if String((rows.get(other, {}) as Dictionary).get("later", "")) == String(r.get("later", "")) and not bool(r.get("kind", false)):
						held[pid][ak][other]["said"] = today
				if bool(r.get("kind", false)):
					e["given"] = true
					start_act("set_drink", man, him, r, {}, {})
				var text := _say_later(man, String(r.get("later", "")), him, 0) if String(r.get("later", "")) != "" else ""
				log.append([row_id, ak, pid, String(r.get("later", "")), "later", text])
				break


## A kindness (`kind`): Harlan stood the house a round (BarService), or carried Earl to Doc's (No Law): the
## barkeep holds it (seen or told), and sets a drink before him a later day.
func kindness(harlan: Node3D, why: String) -> void:
	var r: Dictionary = rows.get("kindness", {})
	if r.is_empty() or harlan == null:
		return
	for pid: String in r.get("minds", []):
		# Each kindness is kept (his regard), the drink one at a time: one owed already, no second.
		if folk.regard != null and String(r.get("regard", "")) != "":
			folk.regard.minded(StringName(pid), String(r.regard))
		var e := holds(StringName(pid), HARLAN, "kindness")
		if not e.is_empty() and not bool(e.get("given", false)):
			log.append(["kindness", HARLAN, pid, why, "", "owed already"])
			continue
		_keep(StringName(pid), HARLAN, "kindness")
		var mine: Dictionary = held[pid][HARLAN]["kindness"]
		mine["why"] = why
		mine["given"] = false
		log.append(["kindness", HARLAN, pid, why, "", ""])


# --- The save --------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"held": held.duplicate(true)}  # (what's owed isn't kept: a save is a sleep, and it's another day)


func from_dict(dd: Dictionary) -> void:
	held = (dd.get("held", {}) as Dictionary).duplicate(true)
	for pid: String in held:
		for ak: String in held[pid]:
			for row_id: String in held[pid][ak]:
				var e: Dictionary = held[pid][ak][row_id]
				for k: String in ["n", "day", "said", "left", "owed", "price", "barred", "until", "rid"]:
					if e.has(k):
						e[k] = int(e[k])  # (JSON gives floats back)


func report() -> Dictionary:
	return {"held": held.duplicate(true), "log": log.slice(-30), "acts": acts.map(func(x: MannersAct) -> String: return x.describe()),
			"surcharge": surcharge(), "ended": ended.duplicate(), "barred": barred(), "barred_till": barred_till(), "fights": _fights.duplicate(true)}
