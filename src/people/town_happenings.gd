class_name TownHappenings
extends RefCounted
## Free roam's small happenings (#993; DESIGN §7 "free roam", Sean 2026-11-15: "minor things happening in
## town you can interact with"): made by the town's systems, never scripted cutscenes. The valley's folk own
## it (`folk.happen`, beside `news`, `regard`, `law`); its numbers and frictions are data
## (config/valley_folk.json `happen`).
## - **Placed from the town's day.** Each town day it plans at most `max_a_day` (seeded by the run and the day:
##   `odds` each kind, a bold thief's `again_odds`), each at an hour in its `hours` when the day's blocks put a
##   cast together (who's at which spot then: `_cast_from_book`); at that hour it casts from who's really there
##   (`_cast_dispute`, `_cast_theft`), trying again each `retry_s` till its hours are out. Never while a scene
##   or an act holds the town (SceneHold, `_story_on`). Nothing planned or running, `step` is one check.
## - **A dispute**: two townsmen in the world near each other whose ties clash (people.json `ties`: `owes`, an
##   `enemy`) or whose drinks do (a spilled drink, both at the bar) face off and argue; it rises (`heat`, a line
##   each `say_s` by its stage) if nobody steps in. Harlan settles it with what he has: a word (G), a shake of
##   the head (HeadGesture), stepping between them (`between_m`): `settled`; or his hand on his gun (a draw
##   within `gun_m`, his hands on either man): `cowed`; a nod eggs them on. Left alone it ends its own way at
##   its height (`end_odds`): one walks off (`quarrel`), a shove, or a fight (a shove and one back: the town's
##   fight, TownNews.fight, TownLaw's window to look away from). Each end is news (TownNews.happen), and
##   regard for what Harlan did (`settled`, `cowed`; the two men's `_him`).
## - **A minor theft**: a light-fingered townsman (`thief_duty_max`) takes something from a man at the bar
##   (`pocket`; a drunk never notices) or the store's goods on its walk (`goods`), seen or not. Who saw the
##   thief holds it (TownNews.happen `theft`); a seer cries out; Harlan within `look_m` gets TownLaw's window
##   (looked away if he lets it go). Unseen, the owner finds it gone `missed_h` on (a drunk, at the sober hour)
##   and holds it with nobody's name. A holder by Harlan tells him (`tell_m`). Known, G at the thief (the badge
##   on, no gun out) takes him (TownLaw.take: the arrest answered, walked in, jailed till `until_h`); G again
##   lets him go (TownLaw's let go, the owner's `let_go_thief`). A thief let go, or who got away with it,
##   is bolder: the next days plan his again (`again_odds`).
## - **Pestering and a fist fight** (#2038, TownTrouble `trouble`): the same shape; and the quick word's town side
##   (`trouble.options`, `trouble.word`: the line for the moment, the man's answer).
## - **The saloon's last hour** (#2238, TownLastHour `last`): something late every night, and closing.
## - **What Harlan's overheard, used** (#2248, TownReplies `replies`): four replies that open on a line he's heard.
## - **Tomorrow remembers tonight** (#2256, TownTomorrow `tomorrow`): the man you laid out comes back with a friend, the
##   debt you stepped into is asked again with what you did in it, the man in the cell wants his breakfast.
## Everything is kept in `history`, the thieves' tally and the grudges, saved with the folk.

const TIES_FILE := "res://docs/story/people.json"
## Who isn't cast: the town drunk (TownDrunk's), and men at these.
const BUSY := ["play", "counter", "sleep", "supper", "breakfast", "dinner", "away", "home"]

var folk: ValleyFolk
var d: Dictionary = {}
## The happenings running: {kind, ...} (see `_start_dispute`, `_start_theft`).
var running: Array = []
## Thefts the day still holds open (to tell, to take the thief for): {rid, thief, owner, thing, known, missed,
## missed_at, day, answered}.
var open: Array = []
## Planned today: {kind, h, tries}.
var due: Array = []
var planned_day := -1
## Every happening that ended: {day, h, kind, end, who, whom, over, harlan}.
var history: Array = []
## The thieves' tally: id -> {n, let_go, jailed, got_away}.
var thieves := {}
## Grudges kept from a happening (#2038): "a>b" -> the day; a dispute between them later is over `grudge`.
var grudges := {}
## Today's fist fights' winners (#2038): id -> {day, rid}: G at one (the badge on) takes him (TownLaw).
var fighters := {}
## Pestering, the fist fight and the quick word (#2038).
var trouble: TownTrouble
## The saloon's last hour (#2238): something late every night, a cut for a debt, closing.
var last: TownLastHour
## Harlan's replies on what he's overheard (#2248).
var replies: TownReplies
## What he did, remembered a later day (#2256).
var tomorrow: TownTomorrow
## Rough men in for an evening (#2279).
var strangers: TownStrangers
## What was said and done, the tests' and the bridge's: [what, ...].
var log: Array = []
var rng := RandomNumberGenerator.new()
var _ties := {}
var _look := 0.0
## Seconds run while there's something planned or going (the retries' clock: the game's may be held).
var _t := 0.0
var _later: Array = []
var _foretell_next := 0.0
## Harlan's deeds since the last step: [kind, target].
var _deeds: Array = []
## Harlan as the last step had him (the lab passes its own: its folk isn't in the tree).
var _harlan: Node3D


func _init(f: ValleyFolk, dials: Dictionary = {}) -> void:
	folk = f
	d = dials
	Events.deed.connect(_on_deed)
	trouble = TownTrouble.new(self)
	money = TownMoney.new(self, d.get("money", {}))
	last = TownLastHour.new(self, d.get("last", {}))
	replies = TownReplies.new(self)
	tomorrow = TownTomorrow.new(self)
	strangers = TownStrangers.new(self)
	Speech.source(&"happening", speech_happening)
	Speech.source(&"planned", speech_planned)


## What each man has on him and who owes whom (#2206: the payday's wages, a debt paid, a pocket picked).
var money: TownMoney
## When (folk._ran) a happening last ran or stood open (a theft not yet told).
var _live_at := -INF
## The hour `book_cast` is asking about (TownTrouble's `stay` reads how long a man's been at his drink by then).
var book_h := 0.0


## Speech's `happening` need (#2056): is one on, or just over (`true`), or one of this kind running ("pester")?
func speech_happening(want: Variant, _speaker: Node, _opts: Dictionary) -> bool:
	if want is String:
		for h: Dictionary in running:
			if String(h.kind) == String(want):
				return true
		return (String(want) == "closing" and last.closing()) or (String(want) == "cut" and not last.now.is_empty())
	var live := not running.is_empty() or not open.is_empty() or folk._ran - _live_at < _n("said_after_s", 30.0)
	return live == bool(want)


## The script's `needs.planned` (#2206): the speaker has one of today's planned happenings of this kind
## still before him ("I'll have my four dollars off him tonight" only while he means to ask for it).
func speech_planned(want: Variant, speaker: Node, _opts: Dictionary) -> bool:
	var man := speaker as HumanBody
	if man == null:
		return false
	for x: Dictionary in due:
		if String(x.kind) == String(want) and (x.get("with", []) as Array).has(String(man.person_id)):
			return true
	return false


func _n(k: String, dflt: float, from: Dictionary = d) -> float:
	return float(from.get(k, dflt))


func _dd() -> Dictionary:
	return d.get("dispute", {})


func _td() -> Dictionary:
	return d.get("theft", {})


# --- Each step ---------------------------------------------------------------------------------------

## Each physics step (ValleyFolk): plan the day once, start what's due, run what's running. Nothing to do:
## one compare and out (the people budget).
func step(delta: float, harlan: Node3D = null) -> void:
	var day := folk.town_day()
	if day != planned_day and (folk.hour() >= _n("plan_h", 12.0) or not open.is_empty()):
		_new_day(day)  # (from noon: the halls and their spots are built by then, for the book's cast)
	money.step()
	last.step(delta)
	replies.step(delta, harlan)
	tomorrow.step(delta, harlan)
	strangers.step(delta, harlan if harlan != null else _player())
	if running.is_empty() and due.is_empty() and open.is_empty() and _later.is_empty() and not replies.going():
		_deeds.clear()
		return
	if not running.is_empty() or not open.is_empty() or replies.going():
		_live_at = folk._ran
	if (not running.is_empty() or not last.now.is_empty() or replies.going()) and not _free_to_start():
		stand_aside("scene")  # (a scene or the story took the town: what's running stops, #2038)
	if harlan == null:
		harlan = _player()
	_harlan = harlan
	_t += delta
	_later_step()
	_foretell_step()
	for i in range(running.size() - 1, -1, -1):
		var h: Dictionary = running[i]
		if h.kind == "dispute":
			_dispute_step(h, delta, harlan)
		elif h.kind == "pester":
			trouble.pester_step(h, delta, harlan)
		elif h.kind == "fight":
			trouble.fight_step(h, delta, harlan)
		elif h.kind == "stay":
			trouble.stay_step(h, delta, harlan)
		elif h.kind == "comeback":
			tomorrow.back_step(h, delta, harlan)
		elif h.kind == "strangers":
			pass  # (`strangers.step`, above: they've a step of their own out of the room too)
		else:
			_theft_step(h, delta)
	_deeds.clear()
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	_open_step(harlan)
	_due_step()


func _harlan_now() -> Node3D:
	return _harlan if _harlan != null and is_instance_valid(_harlan) else _player()


func _player() -> Player:
	return folk.get_tree().get_first_node_in_group(&"player") as Player if folk.is_inside_tree() else null


## A new town day: yesterday's open thefts closed (the thief who wasn't taken got away with it), today planned.
func _new_day(day: int) -> void:
	for o: Dictionary in open:
		if String(o.get("answered", "")) == "" and o.has("left_out"):
			replies.let_lie(o)  # (bread left out for him, #2248: nobody was robbed)
		elif String(o.get("answered", "")) == "":
			_tally(StringName(o.thief), "got_away")
			_close(o, "got_away")
	open.clear()
	due.clear()
	fighters.clear()
	planned_day = day
	plan(day)


## Today's happenings: seeded by the run and the day; each kind by its odds (a bold thief's `again_odds`),
## at most `max_a_day`, each at an hour its cast can be found in the day's book (else not planned).
func plan(day: int) -> Array:
	rng.seed = hash([folk.run_seed, day, "happen"])
	var kinds: Array = ["dispute", "theft", "pester", "fight"]
	for i in range(kinds.size() - 1, 0, -1):  # (shuffled by the day's own seed)
		var j := rng.randi() % (i + 1)
		var k: String = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = k
	# A payday (#2206: the town's full, the men have their wages and a drink in them): more may happen, likelier.
	var pay: Dictionary = d.get("payday", {}) if Calendar.is_payday(day) else {}
	for kind: String in kinds:
		if due.size() >= int(pay.get("max_a_day", _n("max_a_day", 2.0))):
			break
		var odds := minf(float((d.get("odds", {}) as Dictionary).get(kind, 0.5)) * float(pay.get("odds_x", 1.0)), 1.0)
		if kind == "theft" and not bold_thieves().is_empty():
			odds = maxf(odds, _n("again_odds", 0.85))
		if rng.randf() >= odds:
			log.append(["plan_skip", kind, "odds"])
			continue
		var hs: Array = (d.get("hours", {}) as Dictionary).get(kind, [19.0, 23.0])
		var fits: Array = []
		var h := float(hs[0])
		while h <= float(hs[1]):
			if _cast_from_book(kind, h):
				fits.append(h)
			h += 0.25
		if fits.is_empty():
			log.append(["plan_skip", kind, "no cast in the book"])
			continue
		var at_h := float(fits[rng.randi() % fits.size()])
		due.append({"kind": kind, "h": at_h + rng.randf() * 0.2, "tries": 0, "book": book_cast(kind, at_h)})
	# The house's own (#2206: a man who won't go): planned after the four and outside their count, so a day's draws
	# for them are as they were.
	if rng.randf() < float((d.get("odds", {}) as Dictionary).get("stay", 0.0)):
		var shs: Array = (d.get("hours", {}) as Dictionary).get("stay", [21.5, 23.75])
		var sfits: Array = []
		var sh := float(shs[0])
		while sh <= float(shs[1]):
			if _cast_from_book("stay", sh):
				sfits.append(sh)
			sh += 0.25
		if not sfits.is_empty():
			var s_at := float(sfits[rng.randi() % sfits.size()])
			due.append({"kind": "stay", "h": s_at + rng.randf() * 0.2, "tries": 0, "book": book_cast("stay", s_at)})
	# Payday's debts (#2206), outside the count too: a man paid today is asked for what he owes by the one he
	# owes it to, at an hour the book has the two of them in reach of each other.
	var owing: Array = money.owed.keys().filter(func(k: String) -> bool: return money.wage(StringName(k.get_slice(">", 0))) > 0)
	owing.sort()
	# (One he stepped into goes first, #2256, whether the man was paid today or not: the draws are made as they were.)
	var first := "" if pay.is_empty() else tomorrow.debt_first(day, func(o: StringName, t: StringName) -> bool: return not _debt_hours(o, t).is_empty())
	if first != "" and not owing.has(first):
		owing.append(first)
	var asked := 0
	while not pay.is_empty() and not owing.is_empty() and asked < int(pay.get("debts", 1)):
		var k: String = owing[rng.randi() % owing.size()]
		if first != "" and asked == 0 and owing.has(first):
			k = first
		owing.erase(k)
		var ow := StringName(k.get_slice(">", 0))
		var to := StringName(k.get_slice(">", 1))
		var dfits := _debt_hours(ow, to)
		if dfits.is_empty():
			log.append(["plan_skip", "debt", k])
			continue
		due.append({"kind": "dispute", "h": float(dfits[rng.randi() % dfits.size()]) + rng.randf() * 0.2, "tries": 0,
				"book": "%s+%s" % [to, ow], "with": [String(to), String(ow)]})
		asked += 1
	last.plan(day, due)  # (#2238: and something for the saloon's last hour, outside the count)
	tomorrow.plan(day, due)  # (#2256: and who's come about what Harlan did)
	strangers.plan(day)
	log.append(["plan", day, due.map(func(x: Dictionary) -> String: return "%s@%.2f" % [x.kind, x.h])])
	return due


## The hours the book has `ow` and `to` in reach of each other, for a debt's asking.
func _debt_hours(ow: StringName, to: StringName) -> Array:
	var hs: Array = (d.get("hours", {}) as Dictionary).get("dispute", [19.25, 22.5])
	var fits: Array = []
	var h := float(hs[0])
	while h <= float(hs[1]):
		if book_together(ow, to, h):
			fits.append(h)
		h += 0.25
	return fits


## An appointment the town keeps (#1941, #2206): within `foretell.before_h` of a debt's asking, the one
## owed says to whoever's by him that he means to have it tonight, and about when (`happen.debt.means`,
## slots `whom`, `sum`, `when`). Once a plan; not in the hearing of the man who owes; not with trouble on.
func _foretell_step() -> void:
	var f: Dictionary = d.get("foretell", {})
	if f.is_empty() or not running.is_empty() or _t < _foretell_next:
		return
	_foretell_next = _t + _n("try_s", 5.0, f)
	# Only while the asking itself could start (#2206: she said it into the murder's silence, Cody's gun
	# still out; and on the murder's night nothing planned comes, so it would not have been true).
	if not _free_to_start() or (folk.room != null and folk.room.since_trouble < _n("quiet_s", 20.0)):
		return
	var h := folk.hour()
	for x: Dictionary in due:
		var w: Array = x.get("with", [])
		if String(x.kind) != "dispute" or w.size() < 2 or x.has("told") or h >= float(x.h) or h < float(x.h) - _n("before_h", 1.5, f):
			continue
		var to := StringName(w[0])
		var ow := StringName(w[1])
		var m := folk.folk_man(to)
		if m == null or folk.state.get(to) != &"in" or not m.physiology.is_conscious() or money.debt(ow, to) <= 0:
			continue
		if folk.overheard != null and folk.overheard.busy(to):
			continue  # (mid-talk with another: after it)
		var you := _harlan_now()
		if h < float(x.h) - _n("last_h", 0.4, f) and (you == null or you.global_position.distance_to(m.global_position) > _n("you_m", 8.0, f)):
			continue  # (as the overheard talk: kept for him to be by, #2248; near the hour it's said all the same)
		var mo := folk.folk_man(ow)
		if mo != null and mo.global_position.distance_to(m.global_position) < _n("apart_m", 4.5, f):
			continue  # (the man himself would hear it: the asking will do)
		var ear := _ear(to, ow, _n("near_m", 3.5, f))
		if ear == &"":
			continue
		if _say(to, "happen.debt.means", ow, {"sum": TownMoney.words(money.debt(ow, to)), "when": hour_words(float(x.h))}, false, folk.folk_man(ear)) != "":
			x["told"] = true
			log.append(["foretold", String(to), String(ow), float(x.h)])
		return


## Who'd hear `pid` say it: the nearest of the town's people within `near` m, free and calm, not `but`.
func _ear(pid: StringName, but: StringName, near: float) -> StringName:
	var m := folk.folk_man(pid)
	var best := near
	var who: StringName = &""
	for o: StringName in folk.people.keys():
		if o == pid or o == but:
			continue
		var mo := folk.folk_man(o)
		if mo == null or folk.state.get(o) != &"in" or not mo.physiology.is_conscious():
			continue
		var dist := mo.global_position.distance_to(m.global_position)
		if dist < best:
			best = dist
			who = o
	return who


## An hour as a man says it, to the half hour after: 21.3 "half past nine", 21.6 "ten", 24 "midnight".
static func hour_words(h: float) -> String:
	const NAMES := ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven"]
	var halves := int(ceil(h * 2.0 - 0.001))
	var whole := (halves / 2) % 24
	if halves % 2 == 1:
		return "half past %s" % NAMES[whole % 12]
	return "midnight" if whole == 0 else ("noon" if whole == 12 else NAMES[whole % 12])


## Stepping between two men is a step (#2206: a quarrel that began where you already stood, at the man's
## own table, ended in its first second, "All right, deputy. We're done."): you're `inside` their ground
## having been off it (`outside`: clear of it by `between_out_m`) since it began. Stood there from the
## start, you're in the way, not between them, till you step off and in again.
static func stepped_in(h: Dictionary, inside: bool, outside: bool) -> bool:
	if not h.has("stood_in"):
		h["stood_in"] = inside
	if outside:
		h["stood_in"] = false
	return inside and not bool(h.stood_in)


## The planned whose hour has come: cast from who's there now; else again in `retry_s`, till their hours end.
func _due_step() -> void:
	var h := night_hour()
	for i in range(due.size() - 1, -1, -1):
		var x: Dictionary = due[i]
		var hs: Array = (d.get("hours", {}) as Dictionary).get(x.kind, [19.0, 23.0])
		if h < float(x.h) or h < float(hs[0]) or (x.has("next") and _t < float(x.next)):
			continue  # (not yet)
		if h > float(x.get("until", hs[1])):
			due.remove_at(i)
			log.append(["no_cast", String(x.kind)])
			continue
		x.tries = int(x.tries) + 1
		x["next"] = _t + _n("retry_s", 20.0)
		# (Not into a room already in trouble, #2206: the pestering began a second after a fight's first blow.)
		if not _free_to_start() or (folk.room != null and folk.room.since_trouble < _n("quiet_s", 20.0)):
			continue
		if not strangers.h.is_empty():
			continue  # (one trouble in the room at a time: the town's own waits for theirs, #2279)
		if start(String(x.kind), x.get("with", [])):
			due.remove_at(i)
			continue
		# (The night's late one, #2238: its men not there, whichever of the others can be cast.)
		for k: String in x.get("then", []):
			if start(k):
				due.remove_at(i)
				break


## The hour on the town's own night: past midnight it runs on (25.5 is half past one) till the day turns.
func night_hour() -> float:
	var h := folk.hour()
	return h + 24.0 if h < float((folk.data.get("calendar", {}) as Dictionary).get("starts_h", 5.0)) else h


## The town is free roam: no scene or act holding it, and not No Law's first night with its murder still to come
## (#2038: that night's saloon is the story's, whether the murder plays itself or a test starts it).
## (#2078, the continuity soak: the card table's hold on its chairs, no cast, stood every happening aside all evening
## while a hand played. A hold of chairs alone, no cast, holds its chairs, not the town.)
func _free_to_start() -> bool:
	var scene := SceneHold.live.any(func(h: SceneHold) -> bool: return is_instance_valid(h) and not (h.cast.is_empty() and not h.chairs.is_empty()))
	return not scene and not folk._story_on() and not _murder_night()


func _murder_night() -> bool:
	var md: Dictionary = folk._murder_data
	if md.is_empty() or StoryState.has_fact("nolaw.murder"):
		return false
	return TownBarks.in_hours(folk.hour(), float(md.get("earliest", 20.0)) - 1.5, float(md.get("until", 2.0)))


## Everything running stops where it is, quietly (no news, no grudge): its men let go back to their day. A
## scene or the story taking the town, or the hours passing (a sleep, a wait: nobody's fight runs through the
## night, and a save at dawn holds none half-done, #2038).
func stand_aside(why: String) -> void:
	for i in range(running.size() - 1, -1, -1):
		var h: Dictionary = running[i]
		match String(h.kind):
			"dispute":
				_end_dispute(h, "broken", null)
			"pester":
				trouble.end_pester(h, "broken", null)
			"fight":
				trouble.end_fight(h, "broken", null)
			"stay":
				trouble.end_stay(h, "broken", null)
			"comeback":
				tomorrow._off(h, "stood_aside")
			"strangers":
				pass  # (below)
			_:
				_theft_off(h, "broken")
	running.clear()
	last.stand_aside()
	replies.stand_aside()
	tomorrow.stand_aside()
	strangers.stand_aside(why)
	log.append(["stood_aside", why])


## Start a happening of `kind` now from who's where (a cast given in `with`: [a, b] / [thief, owner]).
func start(kind: String, with: Array = []) -> bool:
	if kind == "dispute":
		var c := _cast_dispute() if with.is_empty() else _dispute_cast_of(with[0], with[1])
		return not c.is_empty() and _start_dispute(c)
	if kind in ["pester", "fight", "stay"]:
		var c := trouble.cast(kind, with)
		if c.is_empty():
			return false
		if kind == "stay":
			return trouble.start_stay(c)
		return trouble.start_pester(c) if kind == "pester" else trouble.start_fight(c)
	if kind == "comeback":
		return not with.is_empty() and tomorrow.start_back(StringName(String(with[0])))
	if kind == "cut":
		return last.start_cut(last.cast() if with.is_empty() else {"a": with[0], "b": with[1]})
	var t := _cast_theft() if with.is_empty() else _theft_cast_of(with[0], with[1])
	return not t.is_empty() and _start_theft(t)


# --- Who's who ------------------------------------------------------------------------------------------

## Is townsman `pid` free to be cast (in the world, awake, his own man, not busy at `BUSY`)?
func is_free(pid: StringName) -> bool:
	return may_cast(pid) and not doing(pid) in BUSY


## What his day has `pid` doing now.
func doing(pid: StringName) -> String:
	return String(folk.block_now(folk._person(pid), folk.hour()).get("do", ""))


## `is_free` less what he's busy at (a cut for a debt is at the card table, or over the bar with its keeper).
func may_cast(pid: StringName, at := [&"in"]) -> bool:
	if pid == TownDrunk.ID or pid == &"":
		return false
	var p := folk._person(pid)
	if p.is_empty() or p.has("act") or not folk.state.get(pid) in at:
		return false
	var m: HumanBody = folk.people.get(pid)
	if m == null or not is_instance_valid(m) or not m.physiology.is_conscious() or m.has_meta(&"kept"):
		return false
	if SceneHold.answers_for(&"arrest", m) or (folk.news != null and folk.news._is_story(pid)):
		return false
	if running.any(func(h: Dictionary) -> bool: return h.get("a") == pid or h.get("b") == pid or h.get("w") == pid \
			or h.get("thief") == pid or h.get("owner") == pid or (h.get("crowd", []) as Array).has(pid)):
		return false
	return not (last.now.get("a") == pid or last.now.get("b") == pid)


## `a`'s tie to `b` from the cards (people.json `ties`; either way round: owes/owed, an enemy), else "".
func tie(a: StringName, b: StringName) -> String:
	if _ties.is_empty():
		_ties["_"] = true
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(TIES_FILE)) if FileAccess.file_exists(TIES_FILE) else null
		var ps: Dictionary = (j as Dictionary).get("people", {}) if j is Dictionary else {}
		var back := {"owes": "owed", "owed": "owes"}
		for id: String in ps:
			for e: Variant in (ps[id] as Dictionary).get("ties", []):
				if e is Dictionary and (e as Dictionary).has("id"):
					var kind := String((e as Dictionary).get("kind", ""))
					_ties["%s>%s" % [id, e.id]] = kind
					if not _ties.has("%s>%s" % [e.id, id]):
						_ties["%s>%s" % [e.id, id]] = String(back.get(kind, kind))
	return String(_ties.get("%s>%s" % [a, b], ""))


## What `a` and `b` would fall out over (a key of `dispute.over`), or "": a tie the data names first, else
## a friction of what they're both doing (both at the bar: a spilled drink).
func friction(a: StringName, b: StringName, doing_a: String, doing_b: String) -> String:
	var t := tie(a, b)
	if t in ["owes", "owed"] and money.are_quits(a, b):
		t = ""  # (paid off, #2206: nothing owed to quarrel over)
	if t == "" and (grudges.has("%s>%s" % [a, b]) or grudges.has("%s>%s" % [b, a])):
		t = "enemy"  # (a grudge kept from a happening, #2038)
	var overs: Dictionary = _dd().get("over", {})
	for k: String in overs:
		if t != "" and (overs[k] as Dictionary).get("ties", []).has(t):
			return k
	for k: String in overs:
		var dos: Array = (overs[k] as Dictionary).get("do", [])
		if not dos.is_empty() and dos.has(doing_a) and dos.has(doing_b):
			return k
	return ""


## Does the day's book put these two in reach of each other at hour `h` (a quarrel's `near_m`), each at a spot
## and neither at work that can't be left?
func book_together(a: StringName, b: StringName, h: float) -> bool:
	var pts: Array = []
	for pid: StringName in [a, b]:
		var p := folk._person(pid)
		var bl := folk.block_now(p, h) if not p.is_empty() else {}
		if not bl.has("at") or bl.has("round") or String(bl.get("do", "")) in BUSY or folk.spot(bl.at).is_empty():
			return false
		pts.append(folk.spot_point(folk.spot(bl.at))[0])
	return (pts[0] as Vector3).distance_to(pts[1]) <= _n("near_m", 6.0, _dd())


## Can `kind`'s cast be found at hour `h` in the day's book (the blocks' spots alone, no bodies)? (`book_cast`
## names it.)
func _cast_from_book(kind: String, h: float) -> bool:
	return book_cast(kind, h) != ""


## The cast the day's book has for `kind` at hour `h`: "a+b" (a dispute's two, a theft's thief and owner), or "".
func book_cast(kind: String, h: float) -> String:
	h = fposmod(h, 24.0)  # (the night's hours run past midnight)
	var at := {}
	for p: Dictionary in folk.data.get("people", []):
		var pid := StringName(String(p.id))
		if pid == TownDrunk.ID or p.has("act"):
			continue
		var b := folk.block_now(p, h)
		if not b.has("at") or b.has("round") or (String(b.get("do", "")) in BUSY and not (kind in ["stay", "cut"] and String(b.get("do", "")) == "counter") \
				and not (kind == "cut" and String(b.get("do", "")) == "play")):
			continue
		var sp := folk.spot(b.at)
		if sp.is_empty():
			continue
		at[pid] = [folk.spot_point(sp)[0], String(b.get("do", "")), p]
	if kind == "cut":
		return last.book_cast(at)
	if kind in ["pester", "fight", "stay"]:
		book_h = h
		return trouble.book_cast(kind, at)
	var near := _n("near_m", 6.0, _dd()) if kind == "dispute" else _n("near_m", 12.0, _td())
	for a: StringName in at:
		for b: StringName in at:
			if a == b or (at[a][0] as Vector3).distance_to(at[b][0]) > near:
				continue
			if kind == "dispute" and String(a) < String(b) and friction(a, b, at[a][1], at[b][1]) != "":
				return "%s+%s" % [a, b]
			if kind == "theft" and _thief_like(at[a][2]) and String(at[b][1]) == "drink":
				return "%s+%s" % [a, b]
	return ""


func _thief_like(p: Dictionary) -> bool:
	return float(ValleyFolk.dials_of(p).get("duty", 0.5)) <= _n("thief_duty_max", 0.3, _td())


# --- A dispute --------------------------------------------------------------------------------------------

func _cast_dispute() -> Dictionary:
	var ids: Array = folk.people.keys().filter(func(pid: StringName) -> bool: return is_free(pid))
	ids.sort()
	var found: Array = []
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var c := _dispute_cast_of(ids[i], ids[j])
			if not c.is_empty():
				found.append(c)
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.tied) > int(y.tied))
	if found.is_empty():
		return {}
	var best: Array = found.filter(func(x: Dictionary) -> bool: return x.tied == found[0].tied)
	return best[rng.randi() % best.size()]


func _dispute_cast_of(a: StringName, b: StringName) -> Dictionary:
	if a == b or not is_free(a) or not is_free(b):
		return {}
	var ma: HumanBody = folk.people[a]
	var mb: HumanBody = folk.people[b]
	if ma.global_position.distance_to(mb.global_position) > _n("near_m", 6.0, _dd()):
		return {}
	var da := String(folk.block_now(folk._person(a), folk.hour()).get("do", ""))
	var db := String(folk.block_now(folk._person(b), folk.hour()).get("do", ""))
	var over := friction(a, b, da, db)
	if over == "":
		return {}
	return {"a": a, "b": b, "over": over, "tied": 1 if tie(a, b) != "" else 0}


func _start_dispute(c: Dictionary) -> bool:
	var ma: HumanBody = folk.people[c.a]
	var mb: HumanBody = folk.people[c.b]
	# The hotter man starts it (the lower `duty`, the readier).
	var a: StringName = c.a
	var b: StringName = c.b
	if float(ValleyFolk.dials_of(folk._person(b)).get("duty", 0.5)) < float(ValleyFolk.dials_of(folk._person(a)).get("duty", 0.5)):
		var t := a
		a = b
		b = t
		var tm := ma
		ma = mb
		mb = tm
	# Over a debt the man owed opens (#2206: "You still owe me." came from either man, the one who owed too).
	if String(c.over) == "debt" and tie(a, b) == "owes":
		var t2 := a
		a = b
		b = t2
		var tm2 := ma
		ma = mb
		mb = tm2
	var mid := (ma.global_position + mb.global_position) * 0.5
	var h := {"kind": "dispute", "a": a, "b": b, "over": String(c.over), "heat": 0.0, "say_t": 0.0, "turn": 0,
			"at": mid, "t": 0.0, "gesture": HeadGesture.new(),
			# (the quick word's, #2206: a dispute had none of them, and T by one was an error)
			"words": 0, "stayed": false, "escalated": "", "asked": false, "first": c.get("first", "")}
	running.append(h)
	for pid: StringName in [a, b]:
		folk.state[pid] = &"called"  # his day waits (as a drunk walked in)
	_face_off(h)
	log.append(["dispute", String(a), String(b), String(c.over)])
	tomorrow.debt_opens(h)  # (asked again, #2256: what Harlan did about it is in the asking)
	_dispute_say(h)
	return true


## The two square up `apart_m` apart, each facing the other.
func _face_off(h: Dictionary, apart := -1.0) -> void:
	var ma := folk.folk_man(StringName(h.a))
	var mb := folk.folk_man(StringName(h.b))
	if ma == null or mb == null:
		return
	var dir := mb.global_position - ma.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	var mid: Vector3 = h.at
	var half := (apart if apart > 0.0 else _n("apart_m", 1.4, _dd())) * 0.5
	var pa := mid - dir * half
	var pb := mid + dir * half
	pa.y = ma.global_position.y
	pb.y = mb.global_position.y
	var ba := ma.get_node_or_null(^"Brain") as CivilianBrain
	var bb := mb.get_node_or_null(^"Brain") as CivilianBrain
	if ba != null:
		ba.go_to(pa, pb + Vector3.UP * 1.5)
	if bb != null:
		bb.go_to(pb, pa + Vector3.UP * 1.5)


func _stage(h: Dictionary) -> int:
	var heat := float(h.heat)
	return 0 if heat < 0.34 else (1 if heat < 0.67 else 2)


## The next line, the other man's turn: `happen.<over>.<stage>`.
func _dispute_say(h: Dictionary) -> void:
	var pid := StringName(h.a) if int(h.turn) % 2 == 0 else StringName(h.b)
	var other := StringName(h.b) if pid == StringName(h.a) else StringName(h.a)
	h.turn = int(h.turn) + 1
	# (over a debt the man who owes has his own lines: `happen.debt.owes.<stage>`)
	var side := ".owes" if String(h.over) == "debt" and tie(pid, other) == "owes" else ""
	if int(h.turn) == 1 and String(h.get("first", "")) != "":
		_say(pid, String(h.first), other, h.get("slots", {}), true)  # (sent to ask by Harlan, #2248: his own words for it; or asked again, #2256)
		return
	_say(pid, "happen.%s%s.%d" % [h.over, side, _stage(h)], other, {}, int(h.turn) == 1)  # (its words heard, a beat's silence)


## The lines a man climbs down with: said after what he'd just threatened, never over it (#2230: "I'll put you
## through that bar." and "Fine. Another time." from one man in one instant). And when each man's mouth is free.
const CLIMB_DOWNS := ["happen.settled", "happen.cowed", "happen.pester.off", "happen.stay.man.goes",
		"tomorrow.back.made_up", "tomorrow.back.walked", "tomorrow.back.let_drop"]
const CLIMB_BEAT_S := 0.6
var _mouth := {}


## `pid` says line `id` (the script's words, none his hearers have heard today), naming `other` ({whom}).
func _say(pid: StringName, id: String, other := &"", extra := {}, must := true, at: Node = null) -> String:
	var m := folk.folk_man(pid)
	if m == null:
		return ""
	var name := folk.news.name_of(other) if folk.news != null and other != &"" else "him"
	var slots := {"whom": name, "Whom": TownNews._cap(name)}
	slots.merge(extra, true)
	var text := ""
	if TownScript.has_words("%s.by.%s" % [id, pid]):
		id = "%s.by.%s" % [id, pid]  # (a man with his own way of putting it: a Cornishman's no loudmouth, #2230)
	if folk.barks != null:
		text = folk.barks.words_said(String(pid), id, TownScript.seed_of(String(pid), "%s:%d" % [id, folk.town_day()]),
				folk.town_day(), slots, must)
	if text == "":
		return ""
	var o := {"tier": Speech.Tier.PLAYER if id.begins_with("happen.word.") or id.begins_with("tomorrow.back.word.") or id.begins_with("reply.") else Speech.Tier.HAPPENING, "key": id}
	# (Who it's said to: `other`, where the line is at him; the script's `needs.to` asks after him, #2070.)
	var to: Node = at if at != null else (folk.folk_man(other) if other != &"" else null)  # (`at`: said to him, the deputy, about `other`)
	if to != null:
		o["to"] = to
	if at is Player and (id.begins_with("tomorrow.") or id.begins_with("reply.")):
		o["pin"] = true  # (said once, to his face, of what he did: not lost under the room's chat, #2256, #2272)
	var wait := maxf(Speech.left_s(m), float(_mouth.get(pid, 0.0)) - folk._ran) \
			if id.get_slice(".by.", 0) in CLIMB_DOWNS or id.begins_with("tomorrow.debt.") else 0.0  # (what he did last payday: said, not lost to her last word)
	if wait > 0.0:
		wait += CLIMB_BEAT_S
		folk._later.append([folk._ran + wait, m, text, null, 0.0, o])
	else:
		folk.say_soon(m, text, o)
	_mouth[pid] = folk._ran + maxf(wait, 0.0) + Speech.seconds_of(text)
	folk.heard.append([String(pid), id, text])
	log.append(["said", String(pid), id, text])
	return text


func _dispute_step(h: Dictionary, delta: float, harlan: Node3D) -> void:
	var ma := folk.folk_man(StringName(h.a))
	var mb := folk.folk_man(StringName(h.b))
	if ma == null or mb == null or not ma.physiology.is_conscious() or not mb.physiology.is_conscious():
		_end_dispute(h, "broken", null)
		return
	h.t = float(h.t) + delta
	# Harlan's answers.
	if harlan != null and is_instance_valid(harlan):
		var dist := harlan.global_position.distance_to(h.at as Vector3)
		for x: Array in _deeds:
			if (x[0] == &"draw" and dist <= _n("gun_m", 10.0, _dd())) \
					or (x[0] in [&"shove", &"kick", &"aim_at"] and (x[1] == ma or x[1] == mb)):
				_end_dispute(h, "cowed", harlan)
				return
		var flat := Vector2(harlan.global_position.x - (h.at as Vector3).x, harlan.global_position.z - (h.at as Vector3).z)
		if stepped_in(h, flat.length() <= _n("between_m", 1.2, _dd()), flat.length() > _n("between_m", 1.2, _dd()) + _n("between_out_m", 0.6, _dd())):
			_end_dispute(h, "settled", harlan, "between")
			return
		if harlan is Player and dist <= _n("shake_m", 6.0, _dd()):
			var p := harlan as Player
			var g: StringName = (h.gesture as HeadGesture).feed(rad_to_deg(p.rotation.y), p.get_pitch_degrees(), delta)
			if g == &"shake" and (TownLaw.faced(p, ma, _n("shake_m", 6.0, _dd()) + 1.0, 40.0) or TownLaw.faced(p, mb, _n("shake_m", 6.0, _dd()) + 1.0, 40.0)):
				_end_dispute(h, "settled", harlan, "shake")
				return
			if g == &"nod":
				h.heat = float(h.heat) + _n("nod_heat", 0.2, _dd())  # (egged on)
				log.append(["egged_on", String(h.a)])
	# Over a debt the man's owed out of his own pocket, with the deputy by (#2206): the man owed asks him, once.
	if not bool(h.asked) and float(h.t) >= _n("ask_s", 5.0, _dd()) and harlan != null and is_instance_valid(harlan):
		var owes := money.debtor_of(StringName(h.a), StringName(h.b))
		if owes != &"" and trouble._deputy_by(harlan, h.at as Vector3, _n("ask_m", 8.0, _dd())):
			var owed_to := StringName(h.b) if owes == StringName(h.a) else StringName(h.a)
			if _say(owed_to, String(h.get("ask", "happen.debt.ask")), owes, h.get("slots", {"sum": TownMoney.words(money.debt(owes, owed_to))}), true, harlan) != "":
				h.asked = true
				h.say_t = 0.0
				log.append(["asked", "debt", String(owed_to)])
				trouble.tell_keys(h, harlan)
	var over: Dictionary = (_dd().get("over", {}) as Dictionary).get(h.over, {})
	h.heat = float(h.heat) + delta * float(over.get("rise", 1.0)) / _n("rise_s", 60.0, _dd())
	if float(h.heat) >= 1.0:
		if bool(h.asked):  # (asked, and he let it run: the man owed holds it)
			var owes := money.debtor_of(StringName(h.a), StringName(h.b))
			trouble._stood_by(h, mb if owes == StringName(h.a) else ma)
			tomorrow.debt_note(owes, StringName(h.b) if owes == StringName(h.a) else StringName(h.a), "stood_by")
		_end_on_its_own(h)
		return
	h.say_t = float(h.say_t) + delta
	if float(h.say_t) >= _n("say_s", 5.0, _dd()):
		h.say_t = 0.0
		_dispute_say(h)


## At its height, left alone: one walks off, a shove, or a fight (`end_odds`, seeded).
func _end_on_its_own(h: Dictionary) -> void:
	var odds: Dictionary = _dd().get("end_odds", {"walk": 0.5, "shove": 0.3, "fight": 0.2})
	var r: float = rng.randf() * odds.values().reduce(func(s: float, v: Variant) -> float: return s + float(v), 0.0)
	var how := "walk"
	for k: String in odds:
		r -= float(odds[k])
		if r <= 0.0:
			how = k
			break
	_end_dispute(h, how, null)


## End dispute `h`: `how` settled / cowed (Harlan), walk / shove / fight (on its own), broken (a man gone).
func _end_dispute(h: Dictionary, how: String, harlan: Node3D, by := "") -> void:
	running.erase(h)
	var a := StringName(h.a)
	var b := StringName(h.b)
	var ma := folk.folk_man(a)
	var mb := folk.folk_man(b)
	for pid: StringName in [a, b]:
		if folk.state.get(pid) == &"called":
			folk.state[pid] = &"in"
			folk._due[pid] = true  # back to his day
	var over_say := String(((_dd().get("over", {}) as Dictionary).get(h.over, {}) as Dictionary).get("say", "nothing much"))
	var at: Vector3 = h.at
	var verb := &""
	match how:
		"settled", "cowed":
			verb = StringName(how)
			if folk.regard != null and harlan != null:
				folk.regard.saw_harlan(how, at, harlan, null, [], false)
				for m: HumanBody in [ma, mb]:
					if m != null:
						folk.regard.saw_harlan(how + "_him", at, harlan, m, [], true)
			if by != "quick":  # (the quick word's answer said its own, #2038)
				_say(a if how == "cowed" else b, "happen." + how, b if how == "cowed" else a)
		"went":
			verb = &"settled"  # (a word answered by a man walking off, #2038)
			if folk.regard != null and harlan != null:
				folk.regard.saw_harlan("settled", at, harlan, null, [], false)
			trouble._go(StringName(String(h.get("went", a))))
		"walk":
			verb = &"quarrel"
			_say(b, "happen.walk", a)
		"shove", "fight":
			_say(a, "happen.shove", b)
			_shove(ma, mb)
			if how == "fight":
				offence([a, b])
				_later.append([0.9, func() -> void: _shove(mb, ma)])
	if verb != &"" and folk.news != null and ma != null and mb != null:
		folk.news.happen(verb, ma, mb, at, over_say, [ma, mb], [ma, mb], harlan if how in ["settled", "cowed", "went"] else null)
	if how in ["settled", "cowed", "went"]:
		trouble.grudge(a, b)
		var owes := money.debtor_of(a, b)
		if String(h.over) == "debt" and harlan != null and owes != &"":
			tomorrow.debt_note(owes, b if owes == a else a, "gun" if how == "cowed" else "word")
	var e := {"day": folk.town_day(), "h": snappedf(folk.hour(), 0.01), "kind": "dispute", "end": how, "by": by,
			"who": String(a), "whom": String(b), "over": String(h.over), "harlan": harlan != null}
	history.append(e)
	log.append(["dispute_end", how, by, String(a), String(b)])


## Townsman `m` shoves `at_man`: the game's deed (the town's fight: TownNews, TownLaw) and, with bodies, the push.
func _shove(m: HumanBody, at_man: HumanBody) -> void:
	if m == null or at_man == null or not is_instance_valid(m) or not is_instance_valid(at_man) or not m.physiology.is_conscious():
		return
	var dir := at_man.global_position - m.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	var at := at_man.global_position + Vector3.UP * 1.3 - dir * 0.12
	if at_man.parts.has(&"chest"):
		var k := PlayerShove.knock(24.0, 3.0, at_man._body_mass(), false)
		at_man.take_push(at, dir, float(k.momentum), 0.0, m)
		m.face(at_man.global_position + Vector3.UP * 1.5)
	Events.deed.emit(m, &"shove", at_man, at)
	Events.noise.emit(at, 8.0, &"scuffle", m)
	var harlan := _harlan_now()
	if folk.law != null and folk.news != null and harlan != null:
		folk.law.crime(folk.news.fight_of(m.person_id, at_man.person_id), harlan)  # (TownLaw's own, once a fight)
	log.append(["shove", String(m.person_id), String(at_man.person_id)])


## A fist fight's first blow is the town's fight (#2038): the deed TownNews and TownLaw keep, without the push (the
## fist was its own).
func _shove_law(m: HumanBody, at_man: HumanBody) -> void:
	Events.deed.emit(m, &"shove", at_man, at_man.global_position + Vector3.UP * 1.3)
	var harlan := _harlan_now()
	if folk.law != null and folk.news != null and harlan != null:
		folk.law.crime(folk.news.fight_of(m.person_id, at_man.person_id), harlan)


func _later_step() -> void:
	if _later.is_empty():
		return
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] = float(_later[i][0]) - dt
		if float(_later[i][0]) <= 0.0:
			var f: Callable = _later[i][1]
			_later.remove_at(i)
			f.call()


# --- A minor theft --------------------------------------------------------------------------------------

func _cast_theft() -> Dictionary:
	var ids: Array = folk.people.keys().filter(func(pid: StringName) -> bool: return is_free(pid))
	ids.sort()
	var bold := bold_thieves()
	var found: Array = []
	for t: StringName in ids:
		for o: StringName in ids:
			var c := _theft_cast_of(t, o)
			if not c.is_empty():
				c["bold"] = 1 if bold.has(t) else 0
				found.append(c)
	if found.is_empty():
		return {}
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.bold) > int(y.bold))
	var best: Array = found.filter(func(x: Dictionary) -> bool: return x.bold == found[0].bold)
	return best[rng.randi() % best.size()]


## [thief, owner]: `pocket` (the owner at a drink) or `goods` (the owner the storekeeper at the store's walk).
func _theft_cast_of(t: StringName, o: StringName) -> Dictionary:
	if t == o or not is_free(t) or not is_free(o):
		return {}
	if not _thief_like(folk._person(t)) and not bold_thieves().has(t):
		return {}
	var mt: HumanBody = folk.people[t]
	var mo: HumanBody = folk.people[o]
	if mt.global_position.distance_to(mo.global_position) > _n("near_m", 12.0, _td()):
		return {}
	var b := folk.block_now(folk._person(o), folk.hour())
	var from: Dictionary = _td().get("from", {})
	for k: String in from:
		var f: Dictionary = from[k]
		if f.has("owner") and String(f.owner) != String(o):
			continue
		if f.has("do") and not (f.do as Array).has(String(b.get("do", ""))):
			continue
		if f.has("at") and not (f.at as Array).has(String(b.get("at", ""))):
			continue
		var things: Array = f.get("things", ["something"])
		return {"thief": t, "owner": o, "from": k, "thing": String(things[rng.randi() % things.size()])}
	return {}


func _start_theft(c: Dictionary) -> bool:
	var h := {"kind": "theft", "thief": c.thief, "owner": c.owner, "from": c.from, "thing": c.thing, "t": 0.0}
	running.append(h)
	folk.state[StringName(c.thief)] = &"called"
	var mt := folk.folk_man(StringName(c.thief))
	var mo := folk.folk_man(StringName(c.owner))
	var bt := mt.get_node_or_null(^"Brain") as CivilianBrain
	if bt != null and mo != null:
		var side := mo.global_position - mt.global_position
		side.y = 0.0
		var to := mo.global_position - (side.normalized() if side.length() > 0.05 else Vector3.FORWARD) * 0.7
		folk.roster._stand_up(bt)  # (one sat at a table never got there, #2248: his chair kept him)
		bt.go_to(to, mo.global_position + Vector3.UP * 1.0)
	log.append(["theft", String(c.thief), String(c.owner), String(c.from), String(c.thing)])
	return true


func _theft_step(h: Dictionary, delta: float) -> void:
	var mt := folk.folk_man(StringName(h.thief))
	var mo := folk.folk_man(StringName(h.owner))
	if mt == null or mo == null or not mt.physiology.is_conscious():
		_theft_off(h, "broken")
		return
	h.t = float(h.t) + delta
	if mt.global_position.distance_to(mo.global_position) <= _n("reach_m", 1.0, _td()):
		lift(h)
	elif float(h.t) > _n("walk_s", 40.0, _td()):
		_theft_off(h, "never_got_there")


func _theft_off(h: Dictionary, why: String) -> void:
	running.erase(h)
	var t := StringName(h.thief)
	if folk.state.get(t) == &"called":
		folk.state[t] = &"in"
		folk._due[t] = true
	log.append(["theft_off", why, String(t)])


## The thief at the owner: he takes it. Who saw the thief holds it (the owner only if he noticed: a drunk
## never does, else `notice`); the nearest seer cries out; Harlan by gets TownLaw's window. Returns the record.
func lift(h: Dictionary) -> Dictionary:
	running.erase(h)
	var t := StringName(h.thief)
	var o := StringName(h.owner)
	var mt := folk.folk_man(t)
	var mo := folk.folk_man(o)
	return took(mt, mo, String(h.thing), _harlan_now())


## `mt` took `thing` off `mo` (the lift itself: the tests' door too, Harlan `harlan` or null).
func took(mt: HumanBody, mo: HumanBody, thing: String, harlan: Node3D) -> Dictionary:
	var t := mt.person_id
	var o := mo.person_id
	var at := mo.global_position
	var bo := mo.get_node_or_null(^"Brain") as CivilianBrain
	var drunk := folk.law != null and folk.law.drunk(mo)
	var noticed := not drunk and bo != null and bo.senses != null and bo.senses.sees(mt) and rng.randf() < _n("notice", 0.5, _td())
	var in_it: Array = [mt]
	if noticed:
		in_it.append(mo)
	var r: Dictionary = folk.news.happen(&"theft", mt, mo, at, thing, in_it, [mt]) if folk.news != null else {}
	if not noticed and folk.news != null and folk.news.versions.has(o):
		(folk.news.versions[o] as Dictionary).erase(int(r.id))  # (his back was turned: the record's whom, not his eyes)
	if folk.state.get(t) == &"called":
		folk.state[t] = &"in"
		folk._due[t] = true
	_tally(t, "n")
	var o_rec := {"rid": int(r.get("id", 0)), "thief": String(t), "owner": String(o), "thing": thing, "known": false,
			"missed": noticed, "missed_at": folk._abs_hours() + (_until_sober() if drunk else _n("missed_h", 0.5, _td())),
			"day": folk.town_day(), "answered": "", "at": at}
	# A pocket picked is what was in it (#2206: the money's the owner's own, and goes back from a jailed thief).
	if (((_td().get("from", {}) as Dictionary).get("pocket", {}) as Dictionary).get("things", []) as Array).has(thing):
		o_rec["cents"] = money.move(o, t, money.has(o), "stolen")
	open.append(o_rec)
	# Who saw it cries out: the owner, else the nearest witness (calm, may speak).
	var seers: Array = []
	if folk.news != null:
		for pid: StringName in folk.news.versions:
			if pid != t and not folk.news.version_of(pid, int(r.id)).is_empty():
				seers.append(pid)
	seers.sort_custom(func(x: StringName, y: StringName) -> bool:
		return (0 if x == o else 1) < (0 if y == o else 1))
	var cried := ""
	for pid: StringName in seers:
		var m := folk.folk_man(pid)
		var b := m.get_node_or_null(^"Brain") as CivilianBrain if m != null else null
		if b == null or not TownNews._calm(b) or not b.may_speak():
			continue
		cried = _say(pid, "happen.theft.cry.mine" if pid == o else "happen.theft.cry", t, {"over": thing})
		if cried != "":
			break
	if cried != "" and harlan != null and harlan.global_position.distance_to(at) <= _n("hear_m", 15.0, _td()):
		o_rec.known = true
	if folk.law != null and harlan != null and folk.law.crime(r, harlan, "react.looked_away.theft"):
		o_rec.known = true  # (by him: his to answer, or look away from)
	log.append(["took", String(t), String(o), thing, noticed, seers.size(), o_rec.known])
	return r


## Hours from now till the owner, drunk, comes to (TownLaw's sober hour).
func _until_sober() -> float:
	return (folk.law.sober_until() - folk._abs_hours()) if folk.law != null else 12.0


## The thefts still open: the owner finds it gone; a holder by Harlan tells him.
func _open_step(harlan: Node3D) -> void:
	for o: Dictionary in open:
		if String(o.answered) != "":
			continue
		if not bool(o.missed) and folk._abs_hours() >= float(o.missed_at):
			missed(o)
		if not bool(o.known) and harlan != null:
			tell(o, harlan)


## The owner finds it gone: he holds the theft, nobody's name on it (unless he'd been told), and says so.
func missed(o: Dictionary) -> void:
	o.missed = true
	var own := StringName(o.owner)
	if folk.news != null and folk.news.version_of(own, int(o.rid)).is_empty():
		folk.news.happen_to(own, int(o.rid), &"")
	_say(own, "happen.theft.missed", &"", {"over": String(o.thing)})


## A holder of the theft within `tell_m` of Harlan tells him (who, if he has it): it's known.
func tell(o: Dictionary, harlan: Node3D) -> bool:
	if folk.news == null:
		return false
	for pid: StringName in folk.news.versions:
		if String(pid) == String(o.thief):
			continue
		var v: Dictionary = folk.news.version_of(pid, int(o.rid))
		var m := folk.folk_man(pid)
		if v.is_empty() or m == null or m.global_position.distance_to(harlan.global_position) > _n("tell_m", 4.0, _td()):
			continue
		var b := m.get_node_or_null(^"Brain") as CivilianBrain
		if b == null or not TownNews._calm(b) or not folk.state.get(pid) in [&"in", &"coming"]:
			continue
		var id := "happen.theft.tell" if v.who != &"" else "happen.theft.tell.nobody"
		if pid == StringName(o.owner):
			id += ".mine"
		var owner := folk.news.name_of(StringName(o.owner))
		if _say(pid, id, v.who if v.who != &"" else StringName(o.owner), {"over": String(o.thing), "Over": TownNews._cap(String(o.thing)),
				"owner": owner}) != "":
			o.known = true
			return true
	return false


## The open theft Harlan knows of whose thief `pid` is, or {}.
func known_theft(pid: StringName) -> Dictionary:
	for i in range(open.size() - 1, -1, -1):  # (the last he learned of: what he's just been told of, #2248)
		var o: Dictionary = open[i]
		if StringName(o.thief) == pid and bool(o.known) and String(o.answered) == "":
			return o
	return {}


## The thief G would take: the badge on, no gun out, faced within `lead_m`, his theft known to Harlan.
func thief_in_front(p: Player) -> HumanBody:
	if p == null or not StoryState.has_fact("nolaw.deputy") or (p.drink != null and p.drink.gun_out()):
		return null
	for o: Dictionary in open:
		if not bool(o.known) or String(o.answered) != "":
			continue
		var m := folk.folk_man(StringName(o.thief))
		if m != null and m.physiology.is_conscious() and folk.state.get(m.person_id) in [&"in", &"coming"] \
				and TownLaw.faced(p, m, _n("lead_m", 4.0, _td())) and TownLaw.looked_at(p, m, folk.people, _n("lead_m", 4.0, _td())):
			return m
	return null


## Harlan takes thief `m` (G): TownLaw's arrest and walk in, kept till `until_h` the next morning.
func take(m: HumanBody, harlan: Node3D) -> bool:
	var o := known_theft(m.person_id)
	if o.is_empty() and harlan != null:
		o = _open_of(m.person_id)
	if o.is_empty() or folk.law == null:
		return false
	if not folk.law.take(m, harlan, "theft", folk.law.sober_until(_n("until_h", 9.0, _td()))):
		return false
	o.answered = "taken"
	o.taken_t = _t
	_say(m.person_id, String(o.get("caught", "happen.theft.caught")), StringName(o.owner), {"over": String(o.thing)})
	log.append(["taken", String(m.person_id)])
	return true


## His theft of today: the one he's taken for, else the first.
func _open_of(pid: StringName) -> Dictionary:
	var first := {}
	for o: Dictionary in open:
		if StringName(o.thief) == pid:
			if String(o.answered) == "taken":
				return o
			if first.is_empty():
				first = o
	return first


## TownLaw's word back (#993): a thief jailed or let go. The owner keeps it of Harlan; the thief's tally.
func on_law(verb: StringName, pid: StringName) -> void:
	tomorrow.on_law(verb, pid)
	strangers.on_law(verb, pid)
	var o := _open_of(pid)
	var last := {}
	for e: Dictionary in history:
		if e.kind == "theft" and StringName(String(e.who)) == pid:
			last = e
	if o.is_empty() and last.is_empty():
		return
	var owner := StringName(String(o.get("owner", last.get("whom", ""))))
	if verb == &"jailed":
		_tally(pid, "jailed")
		if folk.regard != null:
			folk.regard.done_to(owner, "jailed_thief" if not o.has("left_out") else "jailed_his_man")
		if o.has("left_out"):
			StoryState.set_fact("town.bread_jailed", true)  # (Hiram's "I ain't looked into it" is done with, #2292)
		if not o.is_empty():
			o.answered = "jailed"
			money.move(pid, owner, int(o.get("cents", 0)), "given_back")
			_close(o, "jailed")
		# (His pockets turned out: whatever else he had of anybody's today goes back with it, #2248.)
		for other: Dictionary in open:
			if other == o or StringName(other.thief) != pid or String(other.answered) in ["jailed", "let_go"]:
				continue
			other.answered = "jailed"
			money.move(pid, StringName(other.owner), int(other.get("cents", 0)), "given_back")
			if folk.regard != null:
				folk.regard.done_to(StringName(other.owner), "jailed_thief" if not other.has("left_out") else "jailed_his_man")
			_close(other, "jailed")
	elif verb == &"let_go":
		if not o.has("left_out"):
			_tally(pid, "let_go")
			if folk.regard != null:
				folk.regard.done_to(owner, "let_go_thief")
		_say(pid, "happen.theft.let_go", owner)
		if not o.is_empty():
			o.answered = "let_go"
			_close(o, "let_go")
		elif not last.is_empty():
			last.end = "let_go"


func _close(o: Dictionary, how: String) -> void:
	history.append({"day": int(o.day), "h": snappedf(folk.hour(), 0.01), "kind": "theft", "end": how, "by": "",
			"who": String(o.thief), "whom": String(o.owner), "over": String(o.thing), "harlan": how != "got_away"})
	log.append(["theft_end", how, String(o.thief)])


func _tally(pid: StringName, k: String) -> void:
	var e: Dictionary = thieves.get(String(pid), {"n": 0, "let_go": 0, "jailed": 0, "got_away": 0})
	e[k] = int(e.get(k, 0)) + 1
	thieves[String(pid)] = e


## Thieves bolder for it: let go or got away with it more often than jailed.
func bold_thieves() -> Array:
	var out: Array = []
	for k: String in thieves:
		var e: Dictionary = thieves[k]
		if int(e.get("let_go", 0)) + int(e.get("got_away", 0)) > int(e.get("jailed", 0)):
			out.append(StringName(k))
	return out


# --- Harlan's word ----------------------------------------------------------------------------------------

func _on_deed(actor: Node, kind: StringName, target: Node, _at: Vector3) -> void:
	if not actor is Player:
		return
	tomorrow.deed(kind, target)
	if not running.is_empty():
		_deeds.append([kind, target])


## The dispute Harlan's word reaches (within `word_m`), else {}.
func dispute_near(p: Node3D) -> Dictionary:
	if p == null:
		return {}
	for h: Dictionary in running:
		if h.kind == "dispute" and p.global_position.distance_to(h.at as Vector3) <= _n("word_m", 8.0, _dd()):
			return h
	return {}


## G's words when this is his (ValleyFolk.shout_words asks it before TownLaw): a dispute by, a thief walked
## in (let go), a known thief faced (taken). "" when it isn't.
func shout_words(p: Node3D) -> String:
	var pl := p as Player
	if pl != null and pl.wounds != null and pl.wounds._at_cards():
		return ""  # (sat at the cards, G calls a cheat: the table's, not a dispute's by it, #2038)
	var out := strangers.shout_words(p)
	if out != "":
		return out
	if not dispute_near(p).is_empty():
		return "That's enough, the both of you. Settle it."
	var led := _led_thief()
	if led != &"" and (_held(led) or not _sure(led)):
		# (a second G in the first `hold_s` isn't a let-go: playtest 2026-12-10 let a man go by pressing twice)
		return "Walk. The jail's that way."
	if led != &"":
		return "Go on, then. Don't let me catch you at it again."
	if thief_in_front(p as Player) != null:
		return "You. Turn out your pockets. You're coming with me."
	if fighter_in_front(p as Player) != null:
		return "You. That's enough brawling. You're coming with me."
	return ""


func shouted(p: Node3D) -> bool:
	if strangers.shouted(p):
		return true
	var h := dispute_near(p)
	if not h.is_empty():
		_end_dispute(h, "settled", p, "word")
		return true
	var led := _led_thief()
	if led != &"" and _held(led):
		return true
	if led != &"" and not _sure(led):
		_unsure = {"id": led, "t": _t}
		if p is Player and (p as Player).wounds != null:
			(p as Player).wounds.say(LET_GO_CUE, _n("sure_s", 6.0, _td()))
		return true
	if led != &"":
		_unsure = {}
		folk.law.stop_lead(led)
		return true
	var m := thief_in_front(p as Player)
	if m != null:
		return take(m, p)
	var f := fighter_in_front(p as Player)
	if f != null and folk.law != null and folk.law.take(f, p, "fight", folk.law.sober_until(_n("until_h", 9.0, _td()))):
		fighters.erase(String(f.person_id))
		if folk.badge != null:
			folk.badge.job.fines.answered(f.person_id)
		log.append(["taken", String(f.person_id), "fight"])
		return true
	return false


## These have been at fists in town: the deputy may fine them for it today (#2272, TownFines).
func offence(ids: Array, kind := "fight") -> void:
	if folk.badge != null:
		for pid: StringName in ids:
			folk.badge.job.fines.offence(pid, kind)


## Today's fist fight's winner G would take (#2038): the badge on, no gun out, faced within `lead_m`.
func fighter_in_front(p: Player) -> HumanBody:
	if p == null or fighters.is_empty() or not StoryState.has_fact("nolaw.deputy") or (p.drink != null and p.drink.gun_out()):
		return null
	for pid: String in fighters:
		var m := folk.folk_man(StringName(pid))
		if m != null and m.physiology.is_conscious() and folk.state.get(m.person_id) in [&"in", &"coming"] \
				and TownLaw.faced(p, m, _n("lead_m", 4.0, _td())) and TownLaw.looked_at(p, m, folk.people, _n("lead_m", 4.0, _td())):
			return m
	return null


## Just taken: G within `hold_s` (real seconds) of the taking holds him rather than letting him go.
func _held(thief: StringName) -> bool:
	for o: Dictionary in open:
		if StringName(o.thief) == thief and String(o.answered) == "taken":
			return _t - float(o.get("taken_t", -1e9)) < _n("hold_s", 3.0, _td())
	return false


## G by a man you're walking in asks first, on the screen, and lets him go the second time (played blind, #2292: a G meant for
## something else let the thief off with no word of what it would do).
const LET_GO_CUE := "G again: let him go."
var _unsure := {}


func _sure(led: StringName) -> bool:
	return _unsure.get("id", &"") == led and _t - float(_unsure.t) < _n("sure_s", 6.0, _td())


func _led_thief() -> StringName:
	if folk.law == null:
		return &""
	for o: Dictionary in open:
		if String(o.answered) == "taken" and folk.law.taking(StringName(o.thief)):
			return StringName(o.thief)
	return &""


# --- Saved, and the bridge's ------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"thieves": thieves.duplicate(true), "history": history.slice(-40), "grudges": grudges.duplicate(), "money": money.to_dict(),
			"replies": replies.to_dict(), "tomorrow": tomorrow.to_dict(), "strangers": strangers.to_dict()}


func from_dict(s: Dictionary) -> void:
	thieves = (s.get("thieves", {}) as Dictionary).duplicate(true)
	history = (s.get("history", []) as Array).duplicate(true)
	grudges = (s.get("grudges", {}) as Dictionary).duplicate()
	money.from_dict(s.get("money", {}))
	replies.from_dict(s.get("replies", {}))
	tomorrow.from_dict(s.get("tomorrow", {}))
	strangers.from_dict(s.get("strangers", {}))
	fighters.clear()
	last.clear()
	planned_day = -1  # (today planned again from its seed: a save is at dawn)
	running.clear()
	open.clear()
	due.clear()
	_later.clear()


func report() -> Dictionary:
	return {"due": due.duplicate(true), "running": running.map(func(h: Dictionary) -> Dictionary:
				var x := h.duplicate()
				x.erase("gesture")
				return x),
			"open": open.duplicate(true), "history": history.slice(-10), "thieves": thieves.duplicate(true), "log": log.slice(-20)}
