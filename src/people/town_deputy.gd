class_name TownDeputy
extends RefCounted
## The deputy's job (#2259; docs/briefs/free-roam-depth.md, step 4; data config/deputy.json, whose _doc has the wage's
## sources and the rules; lines docs/scripts/town.json, scene `deputy`): the work the badge brings, while it's worn.
## The doctor says it all to Harlan's face: TownBadge walks him up and says `lines()`, and tells us each as it's said.
##
## - **The wage** (`wage_due`): so much a day and so much a man put in the jail, on a payday or the first day after he
##   can get to you. Paid as it's said, once; what's owed when he takes the badge is paid then.
## - **The round** (`nights`): asked for of an evening, then every night. E at its doors (`try_door`) walks it; a night
##   may have a door standing open or a lamp left burning. A door you left open is its owner's to find, and to tell.
## - **The cell's morning** (`_cells`): what's to be done with each man still held: kept, or home by noon.
## - **The morning's word**: did you walk it? He goes by what he's heard (TownNews, his own versions) and the jail's
##   book; when he's heard nothing he asks, and a yes the open door gives the lie to is held against you
##   (config/badge.json's `lied`). Then a thing against you and a thing for you, as he has them.
## - **Papers to serve** (#2272): TownPapers `papers`.

const DATA := "res://config/deputy.json"
const DOC := FetchHelp.DOCTOR
## A door shut this soon after it was put open was the nine o'clock locking up, come late (Doors._stand_by_hours).
const SETTLE_S := 4.0
## What the news holds that he'd speak of, worst first, and the good after.
const AGAINST := ["down", "strangers_watched", "strangers_till", "strangers_purse", "strangers_guns", "strangers_beat", "strangers_ran", "strangers_laughed", "strangers_let_take", "strangers_broke", "strangers_handed", "looked_away"]
## News that's the deputy's doing whoever's name he had with it (one telling in three goes wrong): a door left open all
## night, and what nobody but the deputy does.
const NAMELESS := [&"door_left", &"served", &"not_served", &"fined", &"table_paid"]
## What of it goes down in his book as he's told it (`marked`), and that there was fighting.
const MARKS := [&"served", &"not_served", &"fined", &"table_paid"]
const FIGHTS := [&"fist_fight", &"fight_stopped"]
const FOR := ["shooter", "strangers_jail_fight", "strangers_held", "strangers_took", "strangers_tried", "strangers_fight", "strangers_back", "theft", "strangers", "strangers_beaten", "strangers_out", "strangers_let_go", "settled", "fight", "drunk"]
## An evening with strangers in the saloon (#2279, TownStrangers), as he heard it went.
const STRANGERS := [&"strangers_beaten", &"strangers_watched", &"strangers_ran", &"strangers_laughed", &"strangers_out"]
## What they did past the shove (#2286, StrangersGuns); the last two only where it was the deputy's doing.
const ROUGH := [&"strangers_till", &"strangers_purse", &"strangers_guns", &"strangers_beat", &"strangers_fight", &"strangers_back"]
## The night his friends came to the jail for one of them (#2292, StrangersNight).
const NIGHT := [&"strangers_let_take", &"strangers_broke", &"strangers_handed", &"strangers_jail_fight", &"strangers_held", &"strangers_took", &"strangers_tried", &"strangers_let_go"]

var badge: TownBadge
var vf: ValleyFolk
var d: Dictionary
## The town day he first and last asked for the round (-1 never).
var asked_from := -1
var asked_day := -1
## Town day (as text) -> {tried: [places], find: {kind, place, up, done}, answered, round (its news record), left (the open
## door's), closed}: each evening's round since he asked, the last few.
var nights := {}
## Men put in the jail: [{day, at (the folk's absolute hours), whom, name, why, paid, said}].
var arrests: Array = []
## Wages are paid up to this town day (-1 never).
var paid_to := -1
## The town day of his last morning's word (-1 none yet).
var word_day := -1
## What he's heard that he's still to speak of: record id (as text) -> what it was (AGAINST, FOR).
var remarks := {}
## Every record he's taken in (as text), spoken of or not.
var known := {}
## The county's matters he's been told of: record id -> {law, whom (as he was told it), day}.
var marked := {}
## Papers to serve (#2272).
var papers: TownPapers
## The county's money (#2272): fines and the card table's fee, turned in or kept.
var fines: TownFines
## The question he's waiting on (`ask` of its line): "round", or a paper's.
var asking := {"ask": "round"}
var log: Array = []
var _look := 0.0
var _told_night := -1


func _init(b: TownBadge = null, data: Dictionary = {}) -> void:
	badge = b
	vf = b.vf if b != null else null
	d = data if not data.is_empty() else load_data()
	papers = TownPapers.new(self)
	fines = TownFines.new(self)
	Speech.source(&"deputy", speech_deputy)


static func load_data() -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return v if v is Dictionary else {}


func _w() -> Dictionary:
	return d.get("wage", {})


func _r() -> Dictionary:
	return d.get("round", {})


func _m() -> Dictionary:
	return d.get("morning", {})


## The town day the badge was pinned on.
func sworn_day() -> int:
	return int((StoryState.when.get(TownBadge.DEPUTY, [1, -1.0]) as Array)[0])


# --- Each look --------------------------------------------------------------------------------------------

## Once `look_s`, the badge on: the nights gone closed, tonight's round set up, what he's heard taken in.
func step(delta: float, p: Player) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = float(d.get("look_s", 1.0))
	look(p)


func look(p: Player) -> void:
	if not TownBadge.worn():
		return
	listen()
	papers.look()
	fines.look()
	if asked_from < 0:
		return
	var today := vf.town_day()
	for day: int in range(maxi(asked_from, today - 3), today):
		var n := _night(day)
		if not bool(n.closed):
			_close(day, n)
	for k: String in nights.keys():
		if int(k) < today - 4:
			nights.erase(k)
	var h := vf.hour()
	if h >= float((_r().ask_hours as Array)[0]) or h < 5.0:
		_night(today)
	if on_round():
		_set_up(_night(today), p)
		if not bool(_night(today).find.get("up", false)):
			_night(today)["awake"] = true  # (you were about, and there was nothing there to find)
		_found(_night(today), p)
		if plain_door(p) != &"" and p.wounds != null:
			p.wounds.hint(hint_at(plain_door(p)), 2.0 * float(d.get("look_s", 1.0)))
		_tell(p)


## `day`'s round, made (and what's to be found on it drawn) the first time it's asked of.
func _night(day: int) -> Dictionary:
	var k := str(day)
	if not nights.has(k):
		nights[k] = {"tried": [], "find": _draw_find(day), "answered": "", "round": 0, "left": 0, "closed": false}
	return nights[k]


func _draw_find(day: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([vf.run_seed, day, "round"])
	var at: Array = _r().get("find_at", [])
	var kind := String(_r().get("first", "")) if day == asked_from else ""
	var roll := rng.randf()
	var pick := rng.randi()
	if kind == "":
		for c: String in _r().get("finds", {}):
			roll -= float(_r().finds[c])
			if roll < 0.0:
				kind = c
				break
	if kind == "" or at.is_empty():
		return {"kind": ""}
	return {"kind": kind, "place": String(at[pick % at.size()]), "up": false, "done": false}


## Is it the hour for it, and has it been asked for?
func on_round() -> bool:
	return TownBadge.worn() and asked_from >= 0 and vf.town_day() >= asked_from and FolkDayBook.in_hours(vf.hour(), _r().get("hours", [22.0, 4.75]))


func _doors() -> Doors:
	return Doors.find(vf.get_tree()) if vf.is_inside_tree() else null


func _leaf(place: String) -> DoorLeaf:
	var ds := _doors()
	if ds == null or vf.places == null or not vf.places.has(StringName(place)):
		return null
	var l := ds.door_of(StringName(place), vf.places.at(StringName(place)))
	return null if l == null or l.broken() else l


## Who lives at `place` and is in there now.
func keeper(place: String) -> StringName:
	for p: Dictionary in vf.data.get("people", []):
		var id := StringName(String(p.id))
		if String(p.get("home", "")) == place and vf.book != null and vf.book.inside(StringName(place)).has(id):
			return id
	return &""


## Tonight's find put there: out of your sight, its house shut up with somebody in it, and its door not tried already.
func _set_up(n: Dictionary, p: Player) -> void:
	var f: Dictionary = n.find
	if String(f.kind) == "" or bool(f.up) or (n.tried as Array).has(f.place) or keeper(f.place) == &"" or vf.places == null:
		return
	var at := vf.places.at(StringName(String(f.place)))
	if p == null or p.global_position.distance_to(at) < float(_r().unseen_m) or vf.seen(at + Vector3.UP * 1.2):
		return
	if String(f.kind) == "door":
		var l := _leaf(f.place)
		if l == null or not l.is_shut():
			f.kind = ""
			return
		l.lock = &"latch"
		_doors().put(l, float(_r().deg))
	f.up = true
	f["at"] = vf._ran
	_note("found_set", [f.kind, f.place])


## The open door pulled to, by you.
func _found(n: Dictionary, p: Player) -> void:
	var f: Dictionary = n.find
	if String(f.kind) != "door" or not bool(f.up) or bool(f.done):
		return
	var l := _leaf(f.place)
	if l == null or not l.is_shut():
		return
	if p == null or p.global_position.distance_to(l.middle()) > float(_r().by_m):
		if vf._ran - float(f.get("at", -INF)) < SETTLE_S:
			f.up = false  # (the hour's own shutting up, late after a ride or a sleep: put open again)
		else:
			n.find = {"kind": ""}  # (somebody else saw to it)
		return
	f.done = true
	if vf.regard != null and keeper(f.place) != &"":
		vf.regard.done_to(keeper(f.place), "shut_his_door")
	_tried(n, String(f.place), p, "%s was standing open. You pull it to." % _cap(_door_words(f.place)))


## Is his lamp the one left burning (FolkDayBook shows it at the window)?
func lamps() -> Array[StringName]:
	var out: Array[StringName] = []
	if on_round():
		var f: Dictionary = _night(vf.town_day()).find
		if String(f.kind) == "lamp" and bool(f.up) and not bool(f.done):
			out.append(StringName(String(f.place)))
	return out


## What there is to do, once a night, out on the street within sight of any of the doors.
func _tell(p: Player) -> void:
	if p == null or p.wounds == null or not p.input_enabled or _told_night == vf.town_day() or vf.places == null \
			or (vf.room != null and vf.room.inside(p.global_position, 1.0)) or not (_night(vf.town_day()).tried as Array).is_empty():
		return
	for place: String in _r().doors:
		if vf.places.has(StringName(place)) and vf.places.at(StringName(place)).distance_to(p.global_position) < float(_r().tell_m):
			_told_night = vf.town_day()
			p.wounds.say(_keys_round(), Cues.read_s(_keys_round()), false, true)
			return


func _keys_round() -> String:
	return String(d.keys.round).format({"doors": _all_doors()})


## "the store, the bank and the undertaker's".
func _all_doors() -> String:
	var w: Array = (_r().doors as Dictionary).values()
	return "%s and %s" % [", ".join(PackedStringArray(w.slice(0, -1))), w[-1]]


## What that house's door is called: "the store's door".
func _door_words(place: String) -> String:
	var w := String((_r().doors as Dictionary).get(place, "the"))
	return w + (" door" if w.ends_with("'s") else "'s door")


static func _cap(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## Would E at `place`'s door be the round's now?
func wants(place: StringName) -> bool:
	if not on_round() or not (_r().doors as Dictionary).has(String(place)):
		return false
	var n := _night(vf.town_day())
	return not (n.tried as Array).has(String(place))


## The round's door you're at that has no leaf to lay a hand on (the bank's still a plain front), "" for none.
func plain_door(p: Player) -> StringName:
	if p == null or not on_round() or vf.places == null:
		return &""
	for place: String in _r().doors:
		if not vf.places.has(StringName(place)) or not wants(StringName(place)) or _leaf(place) != null:
			continue
		var to := vf.places.at(StringName(place)) - p.global_position
		if absf(to.y) < 1.6 and Vector2(to.x, to.z).length() <= float(_r().get("bank_m", 2.4)):
			return StringName(place)
	return &""


## What E at `place`'s door does while it's the round's, for its hint ("" when it isn't).
func hint_at(place: StringName) -> String:
	if place == &"" or not wants(place):
		return ""
	var f: Dictionary = _night(vf.town_day()).find
	var open := String(f.kind) == "door" and String(f.get("place", "")) == String(place) and bool(f.get("up", false)) and not bool(f.get("done", false))
	return String(d.keys["shut" if open else "try"])


## E at a door of the round's (PlayerDoors, PlayerKnock): tried, in place of a bang on it. False: not the round's.
func try_door(place: StringName, p: Player) -> bool:
	if not wants(place):
		return false
	var n := _night(vf.town_day())
	var f: Dictionary = n.find
	var here: bool = String(f.kind) != "" and String(f.get("place", "")) == String(place) and bool(f.get("up", false)) and not bool(f.get("done", false))
	if here and String(f.kind) == "door":
		var l := _leaf(String(place))
		return l != null and not l.is_shut() and _doors().shut(l, p)  # (standing open: pulled to, and `_found` sees it done)
	var said := "%s: locked." % _cap(_door_words(place))
	if here:
		f.done = true
		said = "You rap on %s. Inside, the lamp goes out." % _door_words(place)
	_tried(n, String(place), p, said)
	return true


func _tried(n: Dictionary, place: String, p: Player, said: String) -> void:
	(n.tried as Array).append(place)
	_note("tried", [place])
	var left := (_r().doors as Dictionary).size() - (n.tried as Array).size()
	if p != null and p.wounds != null:
		p.wounds.say(said + (" That's the round." if left <= 0 else ""), 3.0)
	if GameAudio.enabled() and p != null and vf.places != null and vf.places.has(StringName(place)):
		GameAudio.play(p, &"thump", vf.places.at(StringName(place)) + Vector3.UP * 1.1, {"volume_db": -8.0, "pitch": 1.25})
	# Whoever's in hears his door tried, and who's about sees him at it: one piece of news a night.
	if int(n.round) == 0 and vf.news != null and (keeper(place) != &"" or walked(n)):
		var at := p.global_position if p != null else Vector3.ZERO
		n.round = int(vf.news.law(&"round", null, p, at, {"whom": keeper(place)}).id)


func walked(n: Dictionary) -> bool:
	return (n.tried as Array).size() >= mini(int(_r().get("enough", 2)), (_r().doors as Dictionary).size())


## A night's over: a door left standing open is its owner's to find, and to tell the doctor of.
func _close(day: int, n: Dictionary) -> void:
	n.closed = true
	var f: Dictionary = n.find
	if String(f.kind) != "door" or bool(f.done) or (n.tried as Array).has(f.place) or vf.news == null \
			or (not bool(f.up) and bool(n.get("awake", false))):
		return
	var who: StringName = &""
	for p: Dictionary in vf.data.get("people", []):
		if String(p.get("home", "")) == String(f.place) and who == &"" and not vf.gone_for_good.has(StringName(String(p.id))):
			who = StringName(String(p.id))
	if who == &"":
		return
	n.left = int(vf.news.law(&"door_left", null, null, vf.places.at(StringName(String(f.place))) if vf.places != null else Vector3.ZERO, {"whom": who}).id)
	vf.news._told(who, DOC, int(n.left))
	if vf.regard != null:
		vf.regard.done_to(who, "left_his_door")
	_note("door_left", [day, f.place, who])


# --- The jail's book --------------------------------------------------------------------------------------

## A man put in the jail by Harlan (TownLaw, TownDrunk): the arrest that's paid for, and what the doctor reads.
func booked(whom: StringName, why: String, name := "") -> void:
	if not TownBadge.worn():
		return
	arrests.append({"day": vf.town_day(), "at": vf._abs_hours(), "whom": String(whom), "why": why, "paid": false, "said": false,
			"name": name if name != "" else (vf.news.name_of(whom) if vf.news != null and whom != &"" else "that man")})
	_note("booked", [whom, why])


## Let go by Harlan's own hand: soon after, there was no arrest in it.
func freed(whom: StringName) -> void:
	arrests = arrests.filter(func(a: Dictionary) -> bool:
		return bool(a.paid) or String(a.whom) != String(whom) or vf._abs_hours() - float(a.at) > float(_w().get("let_go_h", 4.0)))


## The arrests not paid for yet: one a man a day, `most_a_day`.
func _fees() -> Array:
	var out: Array = []
	var seen := {}
	for a: Dictionary in arrests:
		var k := "%d:%s" % [int(a.day), a.whom]
		if bool(a.paid) or (String(a.whom) != "" and seen.has(k)) or int(seen.get(int(a.day), 0)) >= int(_w().get("most_a_day", 3)):
			continue
		seen[k] = true
		seen[int(a.day)] = int(seen.get(int(a.day), 0)) + 1
		out.append(a)
	return out


# --- The wage ---------------------------------------------------------------------------------------------

## Cents owed for the days served and not paid, through `day`.
func days_owed(day: int) -> int:
	return maxi(day - maxi(paid_to, sworn_day() - 1), 0) * int(_w().get("month_c", 0)) / int(_w().get("days", 30))


## The payday he's owed for (the last one there's been), 0 for none.
func wage_due() -> int:
	for day: int in range(vf.town_day(), maxi(paid_to, sworn_day()), -1):
		if Calendar.is_payday(day):
			return day if day - sworn_day() >= int(_w().get("first_days", 3)) else 0
	return 0


func _wage_lines(day: int, id := "") -> Array:
	var fees := _fees().size() * int(_w().get("arrest_c", 0))
	var days := days_owed(day)
	var served := papers.fee()
	if days + fees + served <= 0:
		return []
	var off := id == "deputy.wage.off"
	var less := mini(fines.owing(off), days + fees + served)  # (the county's, kept: it comes off)
	if off:  # (squared up: one sum, one line)
		var all := days + fees + served - less
		return [_line(id if less <= 0 else (id + (".less" if all > 0 else ".none")), {"sum": TownMoney.words(all)},
				{"pay": all, "day": day, "fees": true, "papers": papers.unpaid(), "stop": less, "square": true})]
	if id == "":
		id = "deputy.wage" if day == vf.town_day() else "deputy.wage.late"
	var out := [_line(id, {"sum": TownMoney.words(days)}, {"pay": days, "day": day, "fees": fees == 0})]
	if fees > 0:
		out.append(_line("deputy.wage.arrests", {"over": TownMoney.words(fees)}, {"pay": fees, "fees": true}))
	if served > 0:
		out.append(_line("deputy.wage.papers", {"over": TownMoney.words(served)}, {"pay": served, "papers": papers.unpaid()}))
	if less > 0:
		out.append(_line("deputy.wage.stopped", {"over": TownMoney.words(less)}, {"pay": -less, "stop": less}))
	return out


## `say`, what he's still to say, its pay counted again: your answer just now may have put a paper on it.
func recount(say: Array) -> Array:
	var at := -1
	var out: Array = []
	for l: Array in say:
		if l.size() > 2 and (l[2] as Dictionary).has("pay"):
			at = out.size() if at < 0 else at
		else:
			out.append(l)
	return say if at < 0 else out.slice(0, at) + _wage_lines(wage_due()) + out.slice(at)


## Into his hand, as it's said; what he kept of the county's (`stop`) back out of it.
func _pay(x: Dictionary) -> void:
	if x.has("day"):
		paid_to = int(x.day)
	papers.pay(x.get("papers", []))
	if bool(x.get("fees", false)):
		for a: Dictionary in arrests:
			a.paid = true
	if bool(x.get("square", false)):
		fines.square_up()
	fines.stop(int(x.get("stop", 0)))
	var p := badge._player()
	var purse := fines._purse()
	var pay := int(x.pay)
	if purse != null and pay != 0:
		if pay > 0:
			purse.take(pay, &"wage")
		else:
			purse.pay(mini(-pay, purse.cents), &"stopped")
		if p != null and p.wounds != null:
			p.wounds.say(("The county pays you %s. You have %s." if pay > 0 else "%s stopped out of your pay. You have %s.") % [PlayerPurse.money(absi(pay)), PlayerPurse.money(purse.cents)], 4.0)
	_note("paid", [pay])


## The badge taken: what he's owed to the day.
func pay_off() -> Array:
	return _wage_lines(vf.town_day(), "deputy.wage.off")


# --- What he's heard ----------------------------------------------------------------------------------------

## His own versions of the town's news that say something of how the job's done.
func listen() -> void:
	if vf.news == null:
		return
	for rid: int in (vf.news.versions.get(DOC, {}) as Dictionary):
		var k := str(rid)
		_mark(k, rid)
		if known.has(k):
			continue
		var v := vf.news.version_of(DOC, rid)
		var what := _remark_of(rid, v)
		known[k] = what
		if what != "":
			remarks[k] = what
			_note("heard", [what])
		elif v.who == TownNews.HARLAN and v.get("law", &"") != &"round" and badge._since_sworn(vf.news.record(rid)):
			known[k] = "other"


## Record `rid` turned out otherwise than he'd heard it (strangers sent off, and then shot at): he takes it in afresh.
func heard_otherwise(rid: int) -> void:
	known.erase(str(rid))
	remarks.erase(str(rid))


## The county's matters he's been told of go down in his book: told news as small as that fades from every other man
## overnight (TownNews.overnight), and he'd ask next morning after what he'd been told at supper.
func _mark(k: String, rid: int) -> void:
	var v := vf.news.version_of(DOC, rid)
	if marked.has(k) or v.is_empty():
		return
	var fight: bool = TownNews.kind_of(v) == &"fight" or v.get("happen", &"") in FIGHTS
	if fight or v.get("law", &"") in MARKS:
		marked[k] = {"law": "fight" if fight else String(v.law), "whom": String(v.whom), "day": int(vf.news.record(rid).get("day", vf.town_day()))}
		if marked.size() > 40:
			marked.erase(marked.keys()[0])


func _remark_of(rid: int, v: Dictionary) -> String:
	var r := vf.news.record(rid)
	if v.is_empty() or r.is_empty() or r.story or not badge._since_sworn(r):
		return ""
	match TownNews.kind_of(v):
		&"happen":
			if v.happen in STRANGERS:
				return String(v.happen)
			if v.happen in NIGHT:
				return String(v.happen)
			if v.happen in ROUGH:
				return String(v.happen) if ROUGH.find(v.happen) < 4 or bool(v.get("harlan", false)) else ""
			return "settled" if v.happen == &"settled" and bool(v.get("harlan", false)) and v.who != &"" and v.whom != &"" else ""
		&"law":
			return "looked_away" if v.law == &"looked_away" and v.who == TownNews.HARLAN and v.whom != &"" else ""
		&"down":
			return "down" if v.who == TownNews.HARLAN and badge._townsman(v.whom) else ""
	return ""


## Does he hold `verb` of record `rid`? The round has to have reached him as Harlan's; a door that stood open all night
## says the street wasn't walked past it, whoever's name he had with it (played: he took a lie for the truth, and told
## Harlan of the open door in the next breath).
func _has(rid: int, verb: StringName) -> bool:
	if rid <= 0 or vf.news == null:
		return false
	if marked.has(str(rid)) and marked[str(rid)].law == String(verb):
		return true
	var v := vf.news.version_of(DOC, rid)
	return not v.is_empty() and v.get("law", &"") == verb and (verb in NAMELESS or v.who == TownNews.HARLAN)


## What he's just spoken of to Harlan he's no need to tell him again as news.
func _told_you(rid: int) -> void:
	if rid > 0 and vf.news != null:
		vf.news.said(DOC, rid)


# --- What he says -------------------------------------------------------------------------------------------

func _line(id: String, slots := {}, info := {}) -> Array:
	return [id, TownScript.pick([id], TownScript.seed_of("doctor", "%s:%d" % [id, vf.town_day()]), slots), info]


## Everything he has to say to Harlan now, in order, each [id, text, what it settles]; [] nothing. `plain`: he's just had
## a word with him about the badge, and it's no time for how he's doing.
func lines(plain := false) -> Array:
	if not TownBadge.worn():
		return []
	var h := vf.hour()
	var out: Array = []
	if word_day != vf.town_day() and vf.town_day() > sworn_day() and FolkDayBook.in_hours(h, _m().get("hours", [7.0, 12.0])):
		out = _round_word()
		out += _county()
		if not plain:
			out += _remarks()
		out += _cells()
		if out.is_empty() and word_day < 0 and not plain and _heard_nothing():
			out = [_line("deputy.morning.quiet")]
	var pay := wage_due()
	if pay > 0 and FolkDayBook.in_hours(h, _w().get("hours", [7.0, 21.0])):
		out += _wage_lines(pay)
	if FolkDayBook.in_hours(h, _r().get("ask_hours", [17.0, 20.5])) and asked_day != vf.town_day() and (asked_from < 0 or _let_down()):
		if asked_from < 0:
			out += [_line("deputy.round.ask"), _line("deputy.round.doors", {}, {"asked": true})]
		else:
			out.append(_line("deputy.round.ask.again", {}, {"asked": true}))
	if out.is_empty() and not plain:  # (one matter at a time: the next is another walk out)
		out = fines.day_lines()  # (the table's first: it's of the month's first days, and a paper keeps)
		if out.is_empty():
			out = papers.day_lines()
	return out.filter(func(l: Array) -> bool: return String(l[1]) != "")


## The county's matters of a morning, papers and money: all he has to tell you, and the first thing he has to ask (the round's asked
## already; what else there is keeps till tomorrow).
func _county() -> Array:
	var asked := false
	var out: Array = []
	for l: Array in papers.morning() + fines.morning():
		if (l[2] as Dictionary).has("ask"):
			if asked:
				continue
			asked = true
		out.append(l)
	return out


func _heard_nothing() -> bool:
	return badge.heard.is_empty() and known.values().all(func(x: String) -> bool: return x == "")


## Last night's round wasn't walked, as he has it.
func _let_down() -> bool:
	return String((nights.get(str(vf.town_day() - 1), {}) as Dictionary).get("answered", "")) in ["no", "silent", "lied"]


func _last_night() -> Dictionary:
	var n: Dictionary = nights.get(str(vf.town_day() - 1), {})
	return n if not n.is_empty() and bool(n.closed) and String(n.answered) == "" else {}


func _round_word() -> Array:
	var n := _last_night()
	if n.is_empty():
		return []
	if _has(int(n.round), &"round") and walked(n) and not _has(int(n.left), &"door_left"):
		return [_line("deputy.round.heard", {}, {"answer": "heard"})]
	return [_line("deputy.round.asks", {}, {"ask": "round"})]


## How to answer him, on the screen.
func ask_keys() -> String:
	return String((d.get("keys", {}) as Dictionary).get("asks" if asking.ask == "round" else "asks_" + String(asking.ask), ""))


## Harlan's answer to what he asked (`asking`; the round's "Did you walk it?" here): &"nod", &"shake" or &"" (nothing).
## What he says to it.
func answer(g: StringName) -> Array:
	if asking.ask == "paper":
		return papers.answer(String(asking.paper), g)
	if asking.ask != "round":
		return fines.answer(String(asking.ask), g)
	var n := _last_night()
	if n.is_empty():
		return []
	var left := _has(int(n.left), &"door_left")
	var place := String(n.find.get("place", ""))
	if left:  # (whose door, as he was told it)
		var whose := String(vf._person(StringName(String(vf.news.version_of(DOC, int(n.left)).get("whom", &"")))).get("home", ""))
		place = whose if (_r().doors as Dictionary).has(whose) else place
	var slots := {"where": String((_r().doors as Dictionary).get(place, "the store"))}
	slots["where"] += "" if String(slots.where).ends_with("'s") else "'s"
	var id := "deputy.round.silent"
	var how := "silent"
	if g == &"nod":
		how = "yes"
		id = "deputy.round.good"
		if walked(n):
			if left:
				id = "deputy.round.missed"
			elif bool(n.find.get("done", false)):
				id = "deputy.round.good." + String(n.find.kind)
		elif left:
			how = "lied"
			id = "deputy.round.lied"
	elif g == &"shake":
		how = "no"
		id = "deputy.round.no.door" if left else "deputy.round.no"
	n["answered"] = how
	_told_you(int(n.round))
	if left:
		_told_you(int(n.left))
	_note("answered", [how, walked(n)])
	if how == "lied":
		lied()
	return [_line(id, slots)]


## He has it that Harlan told him what wasn't so, and has said it to his face.
func lied() -> void:
	_his_own(&"lied", DOC)


## What the doctor knows for himself of Harlan: a piece of news he holds as seen, and needn't tell him.
func _his_own(verb: StringName, whom: StringName) -> int:
	if vf.news == null:
		return 0
	var r := vf.news._new_record(&"rough", Vector3.ZERO)
	var it := {"rough": true, "law": verb, "grave": false, "who": TownNews.HARLAN, "whom": whom}
	r.merge(it, true)
	vf.news._version(DOC, r, &"saw").merge(it.merged({"how": &"saw"}), true)
	_told_you(int(r.id))
	return int(r.id)


## One thing against him, and one for him: of the news he's heard, and the jail's book.
func _remarks() -> Array:
	_settled_after()
	var out: Array = []
	for list: Array in [AGAINST, FOR]:
		for what: String in list:
			var l := _remark(what)
			if not l.is_empty():
				out.append(l)
				break
	return out


## He stood by at first and then got them quiet: it's the quiet that's remembered.
func _settled_after() -> void:
	for k: String in remarks.keys():
		if remarks.get(k, "") != "looked_away":
			continue
		var whom: Variant = vf.news.version_of(DOC, int(k)).get("whom", &"")
		for j: String in remarks:
			var v := vf.news.version_of(DOC, int(j))
			if remarks[j] == "settled" and (v.get("who", &"") == whom or v.get("whom", &"") == whom):
				remarks.erase(k)
				break


func _remark(what: String) -> Array:
	for k: String in remarks:
		if remarks[k] == what:
			var v := vf.news.version_of(DOC, int(k))
			if v.is_empty():
				v = vf.news.record(int(k))
			var whom := vf.news.name_of(StringName(v.get("whom", &"")))
			return _line("deputy.heard." + what, {"whom": whom, "Whom": _cap(whom), "who": vf.news.name_of(StringName(v.get("who", &""))),
					"over": String(v.get("over", "")), "Over": _cap(String(v.get("over", "")))}, {"rid": k})
	for i in range(arrests.size() - 1, -1, -1):
		var a: Dictionary = arrests[i]
		if String(a.why) == what and not bool(a.said) and int(a.day) < vf.town_day() and not _held(StringName(String(a.whom))):
			return _line("deputy.book." + what, {"whom": a.name, "Whom": _cap(a.name)}, {"arrest": i})
	return []


func _held(whom: StringName) -> bool:
	return whom != &"" and vf.law != null and vf.law.kept.values().any(func(e: Dictionary) -> bool: return String(e.whom) == String(whom) and String(e.why) != "drunk")


## His word on the men still held (not the drunks: they go when they're sober).
func _cells() -> Array:
	var out: Array = []
	if vf.law == null:
		return out
	for k: String in vf.law.kept:
		var e: Dictionary = vf.law.kept[k]
		if e.has("word") or String(e.why) == "drunk" or out.size() >= int(_m().get("cells", 2)):
			continue
		var name := String(e.get("name", ""))
		name = name if name != "" else "that man"
		var why := String(e.why) if String(e.why) in ["shooter", "theft", "fight", "strangers"] else ("man" if bool(e.get("folk", false)) else "stranger")
		out.append(_line("deputy.cell." + why, {"whom": name, "Whom": _cap(name),
				"when": TownHappenings.hour_words(fmod(float(e.get("until", float(_m().get("go_h", 12.0)))), 24.0))}, {"cell": k, "why": why}))
	return out


## `l` said out loud: what it settles is so.
func said(l: Array) -> void:
	var x: Dictionary = l[2] if l.size() > 2 else {}
	if x.has("ask"):
		asking = x
	papers.said(x)
	fines.said(x)
	if x.has("answer"):
		_told_you(int(_last_night().round))
		_last_night()["answered"] = String(x.answer)
	if x.has("pay"):
		_pay(x)
	if x.has("rid"):
		remarks.erase(x.rid)
		_told_you(int(x.rid))
	if x.has("arrest"):
		for i in int(x.arrest) + 1:
			arrests[i].said = true
	if x.has("cell") and vf.law.kept.has(x.cell):
		var e: Dictionary = vf.law.kept[x.cell]
		e["word"] = "go" if x.why == "man" else "hold"
		if x.why == "man" and not e.has("until") and bool(e.get("folk", false)):
			e["until"] = floorf(vf._abs_hours() / 24.0) * 24.0 + float(_m().get("go_h", 12.0))
		for a: Dictionary in arrests:
			if String(a.whom) == String(e.whom):
				a.said = true
	if x.has("asked"):
		asked_day = vf.town_day()
		if asked_from < 0:
			asked_from = asked_day
		_told_night = -1
		_night(asked_day)
		var p := badge._player()
		if p != null and p.wounds != null:
			p.wounds.say(_keys_round(), Cues.read_s(_keys_round()), false, true)
	_note("said", [l[0]])


## He's said his piece for the morning.
func said_all() -> void:
	if FolkDayBook.in_hours(vf.hour(), _m().get("hours", [7.0, 12.0])) and vf.town_day() > sworn_day():
		word_day = vf.town_day()


## Speech's `deputy` need: is what a line of his says so, now?
func speech_deputy(want: Variant, _speaker: Node, _opts: Dictionary) -> bool:
	match String(want):
		"owed":
			return days_owed(vf.town_day()) > 0 or not _fees().is_empty() or papers.fee() > 0
		"off":
			return not TownBadge.worn() and StoryState.has_fact(TownBadge.TAKEN)
		"payday":
			return Calendar.is_payday(vf.town_day())
		"asked":
			return asked_from >= 0
		"heard_round":
			return _has(int((nights.get(str(vf.town_day() - 1), {}) as Dictionary).get("round", 0)), &"round")
		"door_left":
			return _has(int((nights.get(str(vf.town_day() - 1), {}) as Dictionary).get("left", 0)), &"door_left")
		"held":
			return vf.law != null and not vf.law.kept.is_empty()
		"quiet":
			return _heard_nothing()
	return papers.speech(String(want)) or fines.speech(String(want))


func _note(what: String, more: Array = []) -> void:
	log.append([what] + more + [snappedf(vf._ran, 0.1)])
	if log.size() > 80:
		log = log.slice(-80)


# --- Saved, and for the bridge --------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"asked_from": asked_from, "asked_day": asked_day, "nights": nights.duplicate(true), "arrests": arrests.duplicate(true),
			"paid_to": paid_to, "word_day": word_day, "remarks": remarks.duplicate(), "known": known.duplicate(), "marked": marked.duplicate(true),
			"papers": papers.to_dict(), "fines": fines.to_dict()}


func from_dict(s: Dictionary) -> void:
	asked_from = int(s.get("asked_from", -1))
	asked_day = int(s.get("asked_day", -1))
	paid_to = int(s.get("paid_to", -1))
	word_day = int(s.get("word_day", -1))
	nights = (s.get("nights", {}) as Dictionary).duplicate(true)
	arrests = (s.get("arrests", []) as Array).duplicate(true)
	remarks = (s.get("remarks", {}) as Dictionary).duplicate()
	known = (s.get("known", {}) as Dictionary).duplicate()
	marked = (s.get("marked", {}) as Dictionary).duplicate(true)
	papers.from_dict(s.get("papers", {}))
	fines.from_dict(s.get("fines", {}))
	asking = {"ask": "round"}
	_told_night = -1


func report() -> Dictionary:
	return {"asked_from": asked_from, "nights": nights.duplicate(true), "arrests": arrests.duplicate(true), "paid_to": paid_to,
			"wage_due": wage_due(), "papers": papers.to_dict(), "fines": fines.to_dict(), "remarks": remarks.duplicate(), "to_say": lines().map(func(l: Array) -> String: return l[0]) if vf != null else [],
			"log": log.slice(-20)}
