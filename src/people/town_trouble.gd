class_name TownTrouble
extends RefCounted
## Free roam's trouble you step into (#2038, Sean 2026-12-17: "interrupting a man harassing a woman in the bar
## with a 'leave it alone' and he chooses to escalate, or telling someone to stop fighting. Very basic"). Two
## happenings on TownHappenings' shape (planned, cast from who's there, never under a scene, lines per stage, heat,
## the news after) and the quick word's town side (QuickWord says it; this picks the line and the man's answer):
## - **Pestering** (`pester`): a hot-tempered man at a drink bothers a woman near him (config `pester.women`). He
##   comes up and talks at her, a line each `say_s`, rising; at stage 1 she answers by her own nerve: under
##   `stays_nerve` she moves off `move_m` and he follows, else she stays and tells him off; the barkeep calls across
##   (`barkeep_m`), a man in the room mutters at stage 2. Settled by the word, a head shake, stepping between them;
##   cowed by a drawn gun or hands on him. Left to its height: a woman of `off_nerve` sees him off herself, else
##   he shoves her (the town's fight, TownLaw's window).
## - **A fist fight** (`fight`): two men whose ties or drinks clash square off (`square_s`, words), then fists: a
##   swing each `swing_s` (the hotter man oftener), each blow a push at the head; a crowd gathers in a ring
##   (`crowd_max`, the nosy first). The man who has taken his `blows` goes down (a blow hard enough to fell him); he
##   gets up and goes to the doctor's; the winner, with the badge on and Harlan by, is TownLaw's to take (G). Broken
##   up by "Break it up." (the answer decides), stepping between, a gun or hands on either.
## - **A man who won't go** (`stay`, #2206: the house starts something with you): a man drunk at the bar late and
##   the man at the counter, who tells him he's had his last; he won't have it. With the badge on and Harlan in the
##   room the barkeep asks him across the bar to see the man out (`happen.stay.ask`, once). A nod: he's obliged and
##   waits (`agreed_rise`); a shake his way: he sees to it himself now. Seen out by the word ("Get out.": the man's
##   answer, drunk), a shake at him, hands on him or a gun (cowed), or G (TownLaw's drunk tank): the barkeep's
##   thanks and, asked, the house's kindness (TownManners `kind`: a glass set before you a later day). Left to its
##   height (`rise_s`) the barkeep comes round himself (MannersAct `put_out` at the man); a hot man (`hot_temper`)
##   goes only once shoved. Asked and nothing done: he holds it (`stood_by_him`).
## - **Asked** (#2206): a woman pestered asks the deputy herself, once, from stage 1 (`pester.ask_m`); left to its
##   end after that, she holds it too.
## - **What Harlan's heard** (#2248, TownReplies): with nothing on, T is a reply to the man he faces.
## - **The quick word** (`options`, `word`): the lines that fit the happening nearest Harlan (within `word.word_m`),
##   and the answer of the nearest man in it, from his nerve, temper (`dials.temper`, else 1 - duty), drink and
##   opinion of Harlan (`mind`, seedable): backs off, mouths off and goes, mouths off and stays, or escalates (a
##   shove, a swing, a hand to his gun). His gun drawn or his hands on the man just now, it's a threat.
## Every end: TownHappenings' history, the news (`TownNews.happen`), regard for what Harlan did, and a grudge kept
## (`hp.grudges`: the man stopped or beaten holds it against the other; a dispute between them later is `grudge`).

var hp: TownHappenings
var folk: ValleyFolk


func _init(h: TownHappenings) -> void:
	hp = h
	folk = h.folk


func _pd() -> Dictionary:
	return hp.d.get("pester", {})


func _fd() -> Dictionary:
	return hp.d.get("fight", {})


func _wd() -> Dictionary:
	return hp.d.get("word", {})


func _sd() -> Dictionary:
	return hp.d.get("stay", {})


static func _n(from: Dictionary, k: String, dflt: float) -> float:
	return float(from.get(k, dflt))


## A man's temper 0..1: his card's `temper` dial, else the want of duty (the lower his duty, the readier).
func temper_of(pid: StringName) -> float:
	var p := _who(pid)
	var dd: Dictionary = p.get("dials", {})
	return float(dd.get("temper", 1.0 - float(ValleyFolk.dials_of(p).duty)))


func nerve_of(pid: StringName) -> float:
	return float(ValleyFolk.dials_of(_who(pid)).nerve)


## His card: the town's, or a stranger's in for the evening (#2279).
func _who(pid: StringName) -> Dictionary:
	return hp.strangers.card(pid) if TownStrangers.is_one(pid) else folk._person(pid)


func is_woman(pid: StringName) -> bool:
	return (_pd().get("women", []) as Array).has(String(pid))


# --- Cast ------------------------------------------------------------------------------------------------

## From the day's book: a pesterer at a drink by a woman ("a+w"), a fight's two ("a+b"), or "".
func book_cast(kind: String, at: Dictionary) -> String:
	for a: StringName in at:
		if is_woman(a):
			continue
		for b: StringName in at:
			if a == b:
				continue
			if kind == "stay":
				# (a man that hour well into his drink, the house's man at his counter)
				var blk := folk.block_now(at[a][2], hp.book_h)
				if String(at[a][1]) == "drink" and String(at[b][1]) == "counter" \
						and ValleyFolk.since(hp.book_h, float(blk.get("from", hp.book_h))) >= _n(folk.data.get("law", {}), "drunk_after_h", 1.0) \
						and not (at[a][0] as Vector3).distance_to(at[b][0]) > _n(_sd(), "near_m", 14.0):
					return "%s+%s" % [a, b]
				continue
			# (as the dispute's: a spot not yet built, in a hall still to come, doesn't rule him out)
			var far := (at[a][0] as Vector3).distance_to(at[b][0])
			if kind == "pester" and is_woman(b) and not far > _n(_pd(), "near_m", 10.0) and _pester_man(a, String(at[a][1])):
				return "%s+%s" % [a, b]
			if kind == "fight" and not is_woman(b) and String(a) < String(b) and not far > _n(_fd(), "near_m", 6.0) \
					and hp.friction(a, b, at[a][1], at[b][1]) != "":
				return "%s+%s" % [a, b]
	return ""


func _pester_man(pid: StringName, doing: String) -> bool:
	return (_pd().get("do", ["drink"]) as Array).has(doing) and temper_of(pid) >= _n(_pd(), "temper_min", 0.5)


## Who's there now for `kind` ([a, b] given: that cast, if it fits). {} if none.
func cast(kind: String, with: Array = []) -> Dictionary:
	if kind == "stay":
		return _stay_cast(with)
	if not with.is_empty():
		return _cast_of(kind, with[0], with[1])
	var ids: Array = folk.people.keys().filter(func(pid: StringName) -> bool: return hp.is_free(pid))
	ids.sort()
	var found: Array = []
	for a: StringName in ids:
		for b: StringName in ids:
			var c := _cast_of(kind, a, b)
			if not c.is_empty():
				found.append(c)
	return {} if found.is_empty() else found[hp.rng.randi() % found.size()]


func _cast_of(kind: String, a: StringName, b: StringName) -> Dictionary:
	if a == b or not hp.is_free(a) or not hp.is_free(b) or is_woman(a):
		return {}
	var ma: HumanBody = folk.people[a]
	var mb: HumanBody = folk.people[b]
	var far := ma.global_position.distance_to(mb.global_position)
	var da := String(folk.block_now(folk._person(a), folk.hour()).get("do", ""))
	var db := String(folk.block_now(folk._person(b), folk.hour()).get("do", ""))
	if kind == "pester":
		if not is_woman(b) or far > _n(_pd(), "near_m", 10.0) or not _pester_man(a, da):
			return {}
		return {"a": a, "w": b}
	if is_woman(b) or String(a) > String(b) or far > _n(_fd(), "near_m", 6.0):
		return {}
	var over := hp.friction(a, b, da, db)
	return {} if over == "" else {"a": a, "b": b, "over": over}


## A man who won't go: the house's man at his counter (`with[1]`, else whoever's at one) and a man drunk in the
## room (`with[0]`, else any free one), within `near_m`.
func _stay_cast(with: Array) -> Dictionary:
	var keep: StringName = &""
	for pid: StringName in ([StringName(with[1])] if with.size() > 1 else folk.people.keys()):
		var m := folk.folk_man(pid)
		if m != null and m.physiology.is_conscious() and folk.state.get(pid) == &"in" \
				and String(folk.block_now(folk._person(pid), folk.hour()).get("do", "")) == "counter" \
				and not hp.running.any(func(h: Dictionary) -> bool: return h.get("b") == pid or h.get("a") == pid):
			keep = pid
			break
	if keep == &"":
		return {}
	var mk := folk.folk_man(keep)
	var ids: Array = [StringName(with[0])] if not with.is_empty() else folk.people.keys()
	ids.sort()
	var found: Array = []
	for a: StringName in ids:
		if a == keep or not hp.is_free(a) or is_woman(a):
			continue
		var ma: HumanBody = folk.people[a]
		var drunk := (ma.has_meta(&"drunk") and bool(ma.get_meta(&"drunk"))) or (folk.law != null and folk.law.drunk(ma))
		if drunk and ma.global_position.distance_to(mk.global_position) <= _n(_sd(), "near_m", 14.0) \
				and (folk.room == null or folk.room.inside(ma.global_position, 1.0)):
			found.append({"a": a, "b": keep})
	return {} if found.is_empty() else found[hp.rng.randi() % found.size()]


# --- Pestering ------------------------------------------------------------------------------------------

func start_pester(c: Dictionary) -> bool:
	var h := {"kind": "pester", "a": c.a, "w": c.w, "heat": 0.0, "say_t": 0.0, "turn": 0, "t": 0.0, "stage": 0,
			"at": folk.folk_man(StringName(c.w)).global_position, "gesture": HeadGesture.new(), "words": 0,
			"stayed": false, "escalated": "", "follow_t": 0.0}
	hp.running.append(h)
	for pid: StringName in [StringName(c.a), StringName(c.w)]:
		folk.state[pid] = &"called"
	_close_in(h)
	hp.log.append(["pester", String(c.a), String(c.w)])
	hp._say(StringName(c.a), "happen.pester.0", StringName(c.w), {}, true)
	return true


## He comes up to her (`close_m`), facing her.
func _close_in(h: Dictionary) -> void:
	var ma := folk.folk_man(StringName(h.a))
	var mw := folk.folk_man(StringName(h.w))
	if ma == null or mw == null:
		return
	var dir := ma.global_position - mw.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.BACK
	var b := ma.get_node_or_null(^"Brain") as CivilianBrain
	if b != null:
		b.go_to(mw.global_position + dir * _n(_pd(), "close_m", 0.8), mw.global_position + Vector3.UP * 1.5)
	h.at = mw.global_position


func pester_step(h: Dictionary, delta: float, harlan: Node3D) -> void:
	var ma := folk.folk_man(StringName(h.a))
	var mw := folk.folk_man(StringName(h.w))
	if ma == null or mw == null or not ma.physiology.is_conscious() or not mw.physiology.is_conscious():
		end_pester(h, "broken", null)
		return
	h.t = float(h.t) + delta
	h.at = mw.global_position
	var by := _harlan_answers(h, [ma], _pd(), delta, harlan, mw.global_position, ma.global_position)
	if by != "":
		end_pester(h, "cowed" if by == "cowed" else "settled", harlan, by)
		return
	var stage := _stage(float(h.heat))
	if stage > int(h.stage):
		h.stage = stage
		_her_answer(h, mw, ma)
		if stage == 1:
			_barkeep(h)
		elif stage == 2:
			_room_says(h, "happen.pester.room", [StringName(h.a), StringName(h.w)])
	# She asks the deputy herself (#2206), once, from stage 1, while he's by.
	if int(h.stage) >= 1 and not bool(h.get("asked", false)) and _deputy_by(harlan, mw.global_position, _n(_pd(), "ask_m", 8.0)) \
			and hp._say(StringName(h.w), "happen.pester.her.ask", StringName(h.a), {}, false, harlan) != "":
		h["asked"] = true
		hp.log.append(["asked", "pester", String(h.w)])
		tell_keys(h, harlan)
	# (told and stayed: he keeps at her, slower: `word.stay_rise`)
	h.heat = float(h.heat) + delta / _n(_pd(), "rise_s", 60.0) * (_n(_wd(), "stay_rise", 0.5) if bool(h.stayed) else 1.0)
	if float(h.heat) >= 1.0:
		end_pester(h, "she_did" if nerve_of(StringName(h.w)) >= _n(_pd(), "off_nerve", 0.75) else "shoved_her", null)
		return
	h.follow_t = float(h.follow_t) - delta
	if float(h.follow_t) <= 0.0:
		h.follow_t = 2.0
		if ma.global_position.distance_to(mw.global_position) > _n(_pd(), "close_m", 0.8) + 0.8:
			_close_in(h)  # (she moved off: he follows)
	h.say_t = float(h.say_t) + delta
	if float(h.say_t) >= _n(_pd(), "say_s", 5.0):
		h.say_t = 0.0
		h.turn = int(h.turn) + 1
		if int(h.turn) % 2 == 0:
			hp._say(StringName(h.w), "happen.pester.her.%d" % _stage(float(h.heat)), StringName(h.a), {}, false)
		else:
			hp._say(StringName(h.a), "happen.pester.%d" % _stage(float(h.heat)), StringName(h.w), {}, false)


static func _stage(heat: float) -> int:
	return 0 if heat < 0.34 else (1 if heat < 0.67 else 2)


## Her answer at a new stage, by her nerve: under `stays_nerve` she moves off `move_m` from him (he follows)
## if there's a way; else she stays and says so.
func _her_answer(h: Dictionary, mw: HumanBody, ma: HumanBody) -> void:
	var w := StringName(h.w)
	if nerve_of(w) < _n(_pd(), "stays_nerve", 0.7) and int(h.stage) == 1:
		var away := mw.global_position - ma.global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.05 else Vector3.FORWARD
		var to := _off_to(mw, away, _n(_pd(), "move_m", 4.0))
		if to != Vector3.INF:
			var b := mw.get_node_or_null(^"Brain") as CivilianBrain
			if b != null:
				b.go_to(to, to + (to - mw.global_position).normalized())
			hp.log.append(["moved_off", String(w)])
			hp._say(w, "happen.pester.her.moves", StringName(h.a), {}, false)
			return
	hp._say(w, "happen.pester.her.%d" % int(h.stage), StringName(h.a), {}, false)


## Where she moves off to: `most` m straight away from him, else turned up to a right angle either way, else
## less far, to somewhere on her own floor she can walk straight to (#2145: straight away from the miner was up
## over saloon B's stage and into the space behind it, and the room's fullest waited two minutes for her).
## Hemmed in all round: INF, and she stays (saloon B's crowd at her spot).
func _off_to(mw: HumanBody, away: Vector3, most: float) -> Vector3:
	var at := mw.global_position
	var space := World.space(mw)
	var skip := FireFlight.exclude(mw)
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 0.5, Layers.STAND, skip)).is_empty():
		return at + away * most  # (no ground at all, the social lab's town: nothing to be in her way)
	for far: float in [most, most * 0.75, most * 0.5]:
		for turn: float in [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0]:
			var to := at + away.rotated(Vector3.UP, deg_to_rad(turn)) * far
			var q := PhysicsRayQueryParameters3D.create(to + Vector3.UP * 2.0, to + Vector3.DOWN * 0.5, Layers.STAND, skip)
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and absf((hit.position as Vector3).y - at.y) < Waypoints.STEP_UP and Waypoints._walkable(space, at, to, skip):
				return to
	return Vector3.INF


## The man behind the bar (a `counter` man within `barkeep_m`) calls across.
func _barkeep(h: Dictionary) -> void:
	for pid: StringName in folk.people:
		var b := folk.block_now(folk._person(pid), folk.hour())
		var m := folk.folk_man(pid)
		if String(b.get("do", "")) == "counter" and m != null and m.physiology.is_conscious() \
				and m.global_position.distance_to(h.at as Vector3) <= _n(_pd(), "barkeep_m", 14.0):
			hp._say(pid, "happen.pester.barkeep", StringName(h.a), {}, false)
			h["barkeep"] = String(pid)
			return


## The nearest free man in the room who isn't in it mutters a line (`id`).
func _room_says(h: Dictionary, id: String, skip: Array) -> void:
	var best: StringName = &""
	var best_d := 12.0
	for pid: StringName in folk.people:
		if skip.has(pid) or not hp.is_free(pid):
			continue
		var m := folk.folk_man(pid)
		var dd := m.global_position.distance_to(h.at as Vector3) if m != null else INF
		if dd < best_d:
			best = pid
			best_d = dd
	if best != &"":
		hp._say(best, id, StringName(h.a), {}, false)


func end_pester(h: Dictionary, how: String, harlan: Node3D, by := "") -> void:
	hp.running.erase(h)
	var a := StringName(h.a)
	var w := StringName(h.w)
	var ma := folk.folk_man(a)
	var mw := folk.folk_man(w)
	_release([a, w])
	var verb := &"pester"
	match how:
		"settled", "cowed", "went":
			verb = &"pester_stopped"
			_regard(how if how != "went" else "settled", h.at, harlan, [ma])
			if by != "quick":
				hp._say(a, "happen.pester.off" if how != "cowed" else "happen.cowed", w)
			hp._say(w, "happen.pester.her.thanks", &"", {}, false)
			if how == "went":
				_go(StringName(String(h.get("went", a))))
		"she_did":
			hp._say(w, "happen.pester.her.off", a)
			_go(a)
			_stood_by(h, mw)
		"shoved_her":
			hp._say(a, "happen.pester.shove", w)
			hp._shove(ma, mw)
			_stood_by(h, mw)
	if how != "broken" and folk.news != null and ma != null and mw != null:
		var r := folk.news.happen(verb, ma, mw, h.at, "a woman at the bar", [ma, mw], [ma], harlan if how in ["settled", "cowed", "went"] else null)
		if folk.news.versions.has(a):
			(folk.news.versions[a] as Dictionary).erase(int(r.id))  # (he doesn't tell it on himself)
	if how != "broken":
		grudge(a, w)
	_ended(h, how, by, a, w, "pestering", harlan)


# --- A man who won't go (#2206) -------------------------------------------------------------------------

## The deputy, by: the badge on, within `m` of `at`, conscious.
func _deputy_by(harlan: Node3D, at: Vector3, m: float) -> bool:
	return harlan != null and is_instance_valid(harlan) and StoryState.has_fact("nolaw.deputy") \
			and not TownManners.floored(harlan as Player) and harlan.global_position.distance_to(at) <= m


## Asked, and it came to its end without him: `asker` holds it (regard `stood_by_him`), if he was still by.
func _stood_by(h: Dictionary, asker: HumanBody) -> bool:
	var harlan := hp._harlan_now()
	if not bool(h.get("asked", false)) or asker == null or folk.regard == null \
			or not _deputy_by(harlan, asker.global_position, _n(_sd(), "by_m", 14.0)):
		return false
	folk.regard.saw_harlan("stood_by_him", h.at, harlan, asker, [], true)
	hp.log.append(["stood_by", String(asker.person_id)])
	return true


func start_stay(c: Dictionary) -> bool:
	var ma := folk.folk_man(StringName(c.a))
	var h := {"kind": "stay", "a": c.a, "b": c.b, "heat": 0.0, "say_t": 0.0, "turn": 0, "t": 0.0, "at": ma.global_position,
			"gesture": HeadGesture.new(), "words": 0, "stayed": false, "escalated": "", "drunk": true, "phase": "told",
			"asked": false, "answer": ""}
	hp.running.append(h)
	hp.log.append(["stay", String(c.a), String(c.b)])
	hp._say(StringName(c.b), "happen.stay.0", StringName(c.a), {}, true)
	return true


func stay_step(h: Dictionary, delta: float, harlan: Node3D) -> void:
	var a := StringName(h.a)
	var b := StringName(h.b)
	var ma := folk.folk_man(a)
	var mb := folk.folk_man(b)
	if ma == null or mb == null or not ma.physiology.is_conscious() or not mb.physiology.is_conscious():
		end_stay(h, "broken", null)
		return
	h.t = float(h.t) + delta
	h.at = ma.global_position
	if folk.law != null and folk.law._led.has(a):
		end_stay(h, "taken", harlan)  # G: he's walked to the jail to sleep it off (TownLaw's drunk tank)
		return
	if folk.state.get(a) != &"in" or (folk.room != null and not folk.room.inside(ma.global_position, 1.5)):
		end_stay(h, "left", null)  # his own day took him off, or he was put through the door
		return
	if String(h.phase) == "house":
		_house_step(h, ma, mb)
		return
	# What Harlan does about it: hands on him or a gun, a shake at him; a nod or a shake to the house's asking.
	var dist := harlan.global_position.distance_to(ma.global_position) if harlan != null and is_instance_valid(harlan) else INF
	for x: Array in hp._deeds:
		if (x[0] == &"draw" and dist <= _n(_sd(), "gun_m", 10.0)) or (x[0] in [&"shove", &"kick", &"aim_at"] and x[1] == ma):
			end_stay(h, "cowed", harlan, "cowed")
			return
	if harlan is Player and dist <= _n(_sd(), "shake_m", 8.0):
		var pl := harlan as Player
		var g: StringName = (h.gesture as HeadGesture).feed(rad_to_deg(pl.rotation.y), pl.get_pitch_degrees(), delta)
		if g == &"shake" and TownLaw.faced(pl, ma, _n(_sd(), "shake_m", 8.0)):
			end_stay(h, "settled", harlan, "shake")
			return
		# (his answer to the asking is given to the man who asked: a shake at a fight across the room said "no" here)
		if g != &"" and bool(h.asked) and String(h.answer) == "" and TownLaw.faced(pl, mb, _n(_sd(), "ask_m", 12.0) + 2.0, 40.0):
			h.answer = "yes" if g == &"nod" else "no"
			hp._say(b, "happen.stay.agreed" if g == &"nod" else "happen.stay.refused", a, {}, false, harlan)
			hp.log.append(["answered", "stay", String(h.answer)])
			if g == &"shake":
				h.heat = 1.0
	# The house asks the deputy, once.
	if not bool(h.asked) and float(h.t) >= _n(_sd(), "ask_s", 6.0) and _deputy_by(harlan, mb.global_position, _n(_sd(), "ask_m", 12.0)) \
			and (folk.room == null or folk.room.inside(harlan.global_position, 1.0)) \
			and hp._say(b, "happen.stay.ask", a, {}, false, harlan) != "":
		h.asked = true
		h.say_t = 0.0
		hp.log.append(["asked", "stay", String(b)])
		tell_keys(h, harlan)
	h.heat = float(h.heat) + delta / _n(_sd(), "rise_s", 75.0) * (_n(_sd(), "agreed_rise", 0.5) if String(h.answer) == "yes" else 1.0) \
			* (_n(_wd(), "stay_rise", 0.5) if bool(h.stayed) else 1.0)
	if float(h.heat) >= 1.0:
		h.phase = "house"
		h["house_t"] = float(h.t)
		if folk.manners != null and folk.room != null:
			folk.manners.start_act("put_out", mb, ma, {}, {}, {})
		return
	h.say_t = float(h.say_t) + delta
	if float(h.say_t) >= _n(_sd(), "say_s", 8.0):
		h.say_t = 0.0
		h.turn = int(h.turn) + 1
		if int(h.turn) % 2 == 1:
			hp._say(a, "happen.stay.man", b, {}, false)
		else:
			hp._say(b, "happen.stay.1", a, {}, false)


## The house sees to it: the barkeep round the bar to him (the act `put_out`); he goes when the man's by him, a
## hot man (`hot_temper`) only once shoved.
func _house_step(h: Dictionary, ma: HumanBody, mb: HumanBody) -> void:
	var act: MannersAct = null
	if folk.manners != null:
		for x: MannersAct in folk.manners.acts:
			if x.man == mb and x.kind == "put_out":
				act = x
	var by := act != null and (act.phase in [&"close", &"shove"] or act.shoves > 0)
	if by and not bool(h.get("told_out", false)):
		h["told_out"] = true
		hp._say(StringName(h.b), "happen.stay.out", StringName(h.a), {}, false)
	var gave_up := act == null and (folk.manners != null and float(h.t) - float(h.house_t) > 1.0)
	if folk.manners == null or folk.room == null or gave_up or (by and (temper_of(StringName(h.a)) < _n(_sd(), "hot_temper", 0.75) or act.shoves > 0)):
		end_stay(h, "house" if not gave_up else "stays", null)


func end_stay(h: Dictionary, how: String, harlan: Node3D, by := "") -> void:
	hp.running.erase(h)
	var a := StringName(h.a)
	var b := StringName(h.b)
	var ma := folk.folk_man(a)
	var mb := folk.folk_man(b)
	var asked := bool(h.get("asked", false))
	match how:
		"settled", "cowed", "went", "taken":
			if how != "taken":
				_regard(how if how != "went" else "settled", h.at, harlan, [ma])
				if by != "quick":
					hp._say(a, "happen.stay.man.goes" if how != "cowed" else "happen.cowed", b)
				_go(a)
			hp._say(b, "happen.stay.thanks", a, {}, false, harlan)
			if asked and folk.manners != null and harlan != null:
				folk.manners.broke("kindness", harlan, h.at)  # what the house asked, done: a glass set before him a later day
		"house":
			hp._say(a, "happen.stay.man.goes", b, {}, false)
			_go(a)
			_stood_by(h, mb)
		"stays":
			_stood_by(h, mb)
	if how in ["settled", "cowed", "went", "house"] and folk.news != null and ma != null and mb != null:
		var by_harlan := how != "house"
		var r := folk.news.happen(&"seen_out" if by_harlan else &"put_out", ma, mb, h.at, "his last drink", [ma, mb], [ma], harlan if by_harlan else null)
		if folk.news.versions.has(a):
			(folk.news.versions[a] as Dictionary).erase(int(r.id))  # (he doesn't tell it on himself)
	if how in ["settled", "cowed", "went", "house"]:
		grudge(a, b)
	_ended(h, how, by, a, b, "his last drink", harlan)


# --- A fist fight ---------------------------------------------------------------------------------------

func start_fight(c: Dictionary) -> bool:
	var a := StringName(c.a)
	var b := StringName(c.b)
	if temper_of(b) > temper_of(a):
		var t := a
		a = b
		b = t
	var ma := folk.folk_man(a)
	var mb := folk.folk_man(b)
	var h := {"kind": "fight", "a": a, "b": b, "over": String(c.get("over", "spill")), "phase": "square", "t": 0.0,
			"say_t": 0.0, "swing_t": 0.0, "heat": 0.0, "at": (ma.global_position + mb.global_position) * 0.5,
			"gesture": HeadGesture.new(), "words": 0, "stayed": false, "escalated": "", "crowd": [],
			"hits": {String(a): 0, String(b): 0}, "can_take": {String(a): _can_take(a), String(b): _can_take(b)}}
	hp.running.append(h)
	for pid: StringName in [a, b]:
		folk.state[pid] = &"called"
	hp._face_off(h, _n(_fd(), "apart_m", 1.2))
	hp.log.append(["fight", String(a), String(b), String(h.over)])
	hp._say(a, "happen.fight.0", b, {}, true)
	return true


## How many blows `pid` takes before he goes down: `blows` [min, max], more for nerve.
func _can_take(pid: StringName) -> int:
	var bl: Array = _fd().get("blows", [3, 6])
	return int(round(lerpf(float(bl[0]), float(bl[1]), clampf(nerve_of(pid) + hp.rng.randf_range(-0.2, 0.2), 0.0, 1.0))))


func fight_step(h: Dictionary, delta: float, harlan: Node3D) -> void:
	var ma := folk.folk_man(StringName(h.a))
	var mb := folk.folk_man(StringName(h.b))
	if ma == null or mb == null or not ma.physiology.is_conscious() or not mb.physiology.is_conscious():
		end_fight(h, "broken", null)
		return
	h.t = float(h.t) + delta
	var by := _harlan_answers(h, [ma, mb], _fd(), delta, harlan, ma.global_position, mb.global_position)
	if by != "":
		end_fight(h, "cowed" if by == "cowed" else "settled", harlan, by)
		return
	if h.phase == "square":
		h.heat = clampf(float(h.t) / _n(_fd(), "square_s", 8.0), 0.0, 1.0)
		h.say_t = float(h.say_t) + delta
		if float(h.say_t) >= _n(_fd(), "say_s", 3.5):
			h.say_t = 0.0
			hp._say(StringName(h.b), "happen.fight.0", StringName(h.a), {}, false)
		if float(h.t) >= _n(_fd(), "square_s", 8.0):
			_fists(h)
		return
	h.swing_t = float(h.swing_t) - delta
	if float(h.swing_t) > 0.0:
		return
	h.swing_t = _n(_fd(), "swing_s", 1.5) * hp.rng.randf_range(0.8, 1.2)
	# The hotter man swings oftener.
	var ta := temper_of(StringName(h.a))
	var tb := temper_of(StringName(h.b))
	var a_swings := hp.rng.randf() < (ta + 0.2) / (ta + tb + 0.4)
	var hitter := ma if a_swings else mb
	var hit := mb if a_swings else ma
	var hid := String(hit.person_id)
	h.hits[hid] = int(h.hits[hid]) + 1
	var down := int(h.hits[hid]) >= int(h.can_take[hid])
	punch(hitter, hit, down)
	if int(h.hits[hid]) == 1 and hitter.person_id == StringName(h.a):
		hp._shove_law(hitter, hit)  # (the town's fight, once: TownNews.fight and TownLaw's window)
	if down:
		h["loser"] = hid
		h["winner"] = String(hitter.person_id)
		end_fight(h, "down", null)
	elif hp.rng.randf() < 0.3:
		hp._say(hitter.person_id, "happen.fight.1", hit.person_id, {}, false)


## Squared up long enough: fists, and a crowd gathers in a ring (the nosy first, at most `crowd_max`).
func _fists(h: Dictionary) -> void:
	h.phase = "fists"
	h.swing_t = 0.3
	hp.log.append(["fists", String(h.a), String(h.b)])
	var near: Array = []
	for pid: StringName in folk.people:
		var m := folk.folk_man(pid)
		if m == null or not hp.is_free(pid) or m.global_position.distance_to(h.at as Vector3) > _n(_fd(), "crowd_m", 12.0):
			continue
		if float(ValleyFolk.dials_of(folk._person(pid)).nosy) < _n(_fd(), "crowd_nosy", 0.4):
			continue
		near.append(pid)
	near.sort_custom(func(x: StringName, y: StringName) -> bool:
		return float(ValleyFolk.dials_of(folk._person(x)).nosy) > float(ValleyFolk.dials_of(folk._person(y)).nosy))
	var n := mini(near.size(), int(_n(_fd(), "crowd_max", 4.0)))
	for i in n:
		var pid: StringName = near[i]
		folk.state[pid] = &"called"
		(h.crowd as Array).append(pid)
		var ang := TAU * float(i) / float(maxi(n, 1)) + 0.7
		var to: Vector3 = (h.at as Vector3) + Vector3(cos(ang), 0.0, sin(ang)) * _n(_fd(), "ring_m", 2.6)
		var m := folk.folk_man(pid)
		to.y = m.global_position.y
		var b := m.get_node_or_null(^"Brain") as CivilianBrain
		if b != null:
			b.go_to(to, (h.at as Vector3) + Vector3.UP * 1.3)
	if n > 0:
		hp._say(near[0], "happen.fight.crowd", StringName(h.a), {}, false)


## A fist from `m` at `at_man`'s head: a push, a bruise; `down` hard enough to put him down (past his catch).
func punch(m: HumanBody, at_man: HumanBody, down := false) -> void:
	if m == null or at_man == null or not is_instance_valid(m) or not is_instance_valid(at_man):
		return
	var dir := at_man.global_position - m.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	var at := at_man.global_position + Vector3.UP * 1.6 - dir * 0.1
	var pd: Dictionary = _fd().get("punch", {})
	if Try.on(&"brawl") and at_man.parts.has(&"head"):
		# `try brawl` (#2141): the brawl's blow in this one's place (its swing, the bruise, the head snapped back).
		TryBrawl.town_punch(m, at_man, down, pd, _n(_fd(), "down_extra", 0.6))
	elif at_man.parts.has(&"head"):
		var k := PlayerShove.knock(_n(pd, "mass", 4.0), _n(pd, "speed", 7.0), at_man._body_mass(), false)
		var mom := float(k.momentum)
		if down:
			mom = maxf(mom, at_man._body_mass() * (at_man.catch_speed() + _n(_fd(), "down_extra", 0.6)))
		at_man.take_push(at, dir, mom, _n(pd, "joules", 45.0), m)
		m.face(at_man.global_position + Vector3.UP * 1.5)
	Events.deed.emit(m, &"hit_fist", at_man, at)
	Events.noise.emit(at, 8.0, &"scuffle", m)
	hp.log.append(["punch", String(m.person_id), String(at_man.person_id), down])


func end_fight(h: Dictionary, how: String, harlan: Node3D, by := "") -> void:
	hp.running.erase(h)
	var a := StringName(h.a)
	var b := StringName(h.b)
	var ma := folk.folk_man(a)
	var mb := folk.folk_man(b)
	var crowd: Array = h.crowd
	_release([a, b] + crowd)
	var verb := &"fight_stopped"
	if h.phase == "fists" and how in ["settled", "cowed", "went"]:
		hp.offence([a, b])
	match how:
		"settled", "cowed", "went":
			_regard(how if how != "went" else "settled", h.at, harlan, [ma, mb])
			if by != "quick":
				hp._say(b, "happen.settled" if how != "cowed" else "happen.cowed", a)
			if how == "went":
				_go(StringName(String(h.get("went", a))))
		"down":
			verb = &"fist_fight"
			var loser := StringName(String(h.loser))
			var winner := StringName(String(h.winner))
			hp._say(winner, "happen.fight.down", loser, {}, false)
			hp._later.append([_n(_fd(), "after_s", 25.0), func() -> void: _to_doctor(loser)])
			hp.fighters[String(winner)] = {"day": folk.town_day(), "rid": 0}
			hp.offence([winner])
			grudge(loser, winner)
	if how != "broken" and folk.news != null and ma != null and mb != null:
		var who := mb if how == "down" and StringName(String(h.winner)) == b else ma
		var whom := ma if who == mb else mb
		var r := folk.news.happen(verb, who, whom, h.at, String(((hp._dd().get("over", {}) as Dictionary).get(h.get("over", ""), {}) as Dictionary).get("say", "nothing much")),
				[ma, mb] + crowd.map(func(pid: StringName) -> HumanBody: return folk.folk_man(pid)).filter(func(m: HumanBody) -> bool: return m != null),
				[ma, mb], harlan if how in ["settled", "cowed", "went"] else null)
		if how == "down":
			hp.fighters[String(h.winner)].rid = int(r.get("id", 0))
	if how in ["settled", "cowed", "went"]:
		grudge(a, b)
	_ended(h, how, by, a, b, String(h.get("over", "")), harlan)


## The man put down, up again: off to the doctor's (his way out the doctor's door), else home.
func _to_doctor(pid: StringName) -> void:
	var m := folk.folk_man(pid)
	if m == null or not m.physiology.alive or not folk.state.get(pid) in [&"in", &"coming"]:
		return
	if m.limp:
		hp._later.append([5.0, func() -> void: _to_doctor(pid)])
		return
	if folk.places != null and folk.places.has(&"doctor"):
		folk._going_to[pid] = [&"doctor", &"errand"]
	_go(pid)
	hp.log.append(["to_doctor", String(pid)])


# --- Shared -----------------------------------------------------------------------------------------------

## What Harlan did about `h` this step: "cowed" (a draw within `gun_m`, hands on one of `men`), "between" (stood
## within `between_m` of the line from `p` to `q`), "shake" (a head shake within `shake_m`); a nod eggs it on.
func _harlan_answers(h: Dictionary, men: Array, dd: Dictionary, delta: float, harlan: Node3D, p: Vector3, q: Vector3) -> String:
	if harlan == null or not is_instance_valid(harlan):
		return ""
	var mid := (p + q) * 0.5
	var dist := harlan.global_position.distance_to(mid)
	for x: Array in hp._deeds:
		if (x[0] == &"draw" and dist <= _n(dd, "gun_m", 10.0)) or (x[0] in [&"shove", &"kick", &"aim_at"] and men.has(x[1])):
			return "cowed"
	var flat := Vector2(harlan.global_position.x - mid.x, harlan.global_position.z - mid.z)
	var seg := Vector2(q.x - p.x, q.z - p.z)
	var from_p := Vector2(harlan.global_position.x - p.x, harlan.global_position.z - p.z)
	var along := clampf(from_p.dot(seg) / maxf(seg.length_squared(), 1e-4), 0.0, 1.0)
	var off := (from_p - seg * along).length()
	var inside := off <= _n(dd, "between_m", 0.9) and along > 0.15 and along < 0.85 or flat.length() < 0.3
	if TownHappenings.stepped_in(h, inside, off > _n(dd, "between_m", 0.9) + _n(dd, "between_out_m", 0.6) or along <= 0.0 or along >= 1.0):
		return "between"
	if harlan is Player and dist <= _n(dd, "shake_m", 6.0):
		var pl := harlan as Player
		var g: StringName = (h.gesture as HeadGesture).feed(rad_to_deg(pl.rotation.y), pl.get_pitch_degrees(), delta)
		# (At them, not a look about the room with your back half to it: she thanked a man 5 m off for it, #2230.)
		if g == &"shake" and men.any(func(m: HumanBody) -> bool: return TownLaw.faced(pl, m, _n(dd, "shake_m", 6.0) + 1.0, 40.0)):
			return "shake"
		if g == &"nod":
			h.heat = float(h.heat) + _n(dd, "nod_heat", 0.2)
			hp.log.append(["egged_on", String(h.a)])
	return ""


func _release(ids: Array) -> void:
	for pid: StringName in ids:
		if folk.state.get(pid) == &"called":
			folk.state[pid] = &"in"
			folk._due[pid] = true


## Off out of it, walking (his day's door, else home).
func _go(pid: StringName) -> void:
	if folk.state.get(pid) in [&"in", &"coming"] and folk.folk_man(pid) != null:
		if folk.places != null:
			folk._send_off(pid, true)
		else:
			folk.state[pid] = &"going"  # (the social lab's town has no places to walk him to)
		hp.log.append(["went", String(pid)])


func _regard(how: String, at: Vector3, harlan: Node3D, men: Array) -> void:
	if folk.regard == null or harlan == null:
		return
	folk.regard.saw_harlan(how, at, harlan, null, [], false)
	for m: HumanBody in men:
		if m != null:
			folk.regard.saw_harlan(how + "_him", at, harlan, m, [], true)


## `pid` holds it against `other` (and, stopped by Harlan, the stopping against him: regard `grudge_him`).
func grudge(pid: StringName, other: StringName) -> void:
	hp.grudges["%s>%s" % [pid, other]] = folk.town_day()


func _ended(h: Dictionary, how: String, by: String, who: StringName, whom: StringName, over: String, harlan: Node3D) -> void:
	var e := {"day": folk.town_day(), "h": snappedf(folk.hour(), 0.01), "kind": String(h.kind), "end": how, "by": by,
			"who": String(who), "whom": String(whom), "over": over, "harlan": harlan != null, "words": int(h.get("words", 0))}
	if h.has("loser"):
		e["loser"] = h.loser
	hp.history.append(e)
	hp.log.append([String(h.kind) + "_end", how, by, String(who), String(whom)])


# --- The quick word ---------------------------------------------------------------------------------------

## The happening Harlan's word reaches (within `word.word_m` of it, the nearest): {} if none.
func near(p: Node3D) -> Dictionary:
	if p == null:
		return {}
	var best := {}
	var best_d := _n(_wd(), "word_m", 8.0)
	for h: Dictionary in hp.running:
		if not h.kind in ["dispute", "pester", "fight", "stay", "comeback", "strangers"] or (h.kind == "stay" and h.get("phase") == "house") or h.get("phase") == "fetch":
			continue
		var dd := p.global_position.distance_to(h.at as Vector3)
		if dd <= best_d:
			best = h
			best_d = dd
	return best


## The lines that fit the moment, the best first (QuickWord shows the first; a second tap the next):
## someone bothering another "Leave it.", a fight or dispute "Break it up.", a man who stayed or squared up to you
## "Get out." or "Easy.", nothing going on "That's enough.".
func options(p: Node3D) -> Array:
	var h := near(p)
	if h.is_empty():
		return ["enough"]
	if h.get("night", false):
		return hp.strangers.night.options()
	if String(h.escalated) != "":
		return ["easy", "get_out"]
	# A quarrel over a debt he could pay out of his own pocket (#2206): "Pay the man." first, told once already or not.
	if h.kind == "dispute" and hp.money.debtor_of(StringName(h.a), StringName(h.b)) != &"":
		return ["pay_up", "get_out"] if bool(h.stayed) else ["pay_up", "break_it_up"]
	if bool(h.stayed):
		return ["get_out", "enough"]
	match String(h.kind):
		"pester":
			return ["leave_it", "get_out"]
		"stay":
			return ["get_out", "easy"]
		"comeback":
			return ["easy", "get_out"]
		"strangers":
			return ["leave_it", "get_out"] if h.lean in ["place", "pester", "shove", "beat"] else \
					(["easy", "get_out"] if hp.strangers.rough.gunned() else ["get_out", "easy"])
		"fight":
			return ["break_it_up", "enough"] if h.get("phase") == "fists" else ["break_it_up", "easy"]
	return ["break_it_up", "easy"]


## What answers an asking, on the screen as he's asked (#2230: "Tell him to pay." and "See him out for me?", and no key
## anyone could find for either): T and the word it'd say; the house's asking takes a nod or a shake as well.
func tell_keys(h: Dictionary, harlan: Node3D) -> void:
	var p := harlan as Player
	if p == null:
		return
	var keys: Dictionary = _wd().get("keys", {})
	var said := String((((_wd().get("lines", {}) as Dictionary).get(options(p)[0], {})) as Dictionary).get("text", ""))
	var text := String(keys.get(String(h.get("tell", h.kind)), keys.get("any", ""))).replace("{word}", said)
	hp.log.append(["keys", String(h.kind), text])
	h["keys"] = text
	if text != "" and p.wounds != null:
		p.wounds.say(text, Cues.read_s(text), false, true)


## A quarrel, a pestering or a man who won't go that he could part: him in reach of a word and looking at one of them.
func could_part(p: Player) -> bool:
	var h := near(p)
	if h.is_empty() or not StoryState.has_fact("nolaw.deputy"):
		return false
	return [h.a, h.get("b", h.a)].any(func(id: Variant) -> bool: return TownLaw.faced(p, folk.folk_man(StringName(id)), _n(_wd(), "word_m", 8.0)))


## The man in `h` the word is to: the nearest of its men (never the woman).
func man_of(h: Dictionary, p: Node3D) -> StringName:
	var ids: Array = [StringName(h.a)] if h.kind in ["pester", "stay"] else [StringName(h.a), StringName(h.b)]
	if h.kind == "comeback":
		ids = [StringName(h.lead)]  # (the one who does the talking, #2256)
	var best: StringName = ids[0]
	var best_d := INF
	for pid: StringName in ids:
		var m := folk.folk_man(pid)
		if m != null and p != null and m.global_position.distance_to(p.global_position) < best_d:
			best = pid
			best_d = m.global_position.distance_to(p.global_position)
	return best


## The mind's inputs for `pid` now: {nerve, temper, drunk, fear, respect, liking, heat, again}.
func mind_of(pid: StringName, h: Dictionary) -> Dictionary:
	var o: Dictionary = folk.regard.opinions(pid) if folk.regard != null else {"fear": 0.0, "respect": 0.0, "liking": 0.0}
	var m := folk.folk_man(pid)
	var drunk := bool(h.get("drunk", false)) or (m != null and m.has_meta(&"drunk") and bool(m.get_meta(&"drunk")))
	if not drunk and folk.law != null and m != null:
		drunk = folk.law.drunk(m)
	var seen := hp.strangers.fear() if TownStrangers.is_one(pid) else 0.0
	return {"nerve": nerve_of(pid), "temper": temper_of(pid), "drunk": drunk, "fear": float(o.fear) + seen,
			"respect": float(o.respect), "liking": float(o.liking), "heat": float(h.get("heat", 0.0)), "again": int(h.get("words", 0))}


## His answer to the word (`deed` &"order" or &"calm", `threat`: a gun drawn or hands on him), from `x` (mind_of)
## and a roll 0..1: his defiance against the `mind.at` steps. Static, for the tests: every answer reachable.
static func answer_of(x: Dictionary, deed: StringName, threat: bool, roll: float, mind: Dictionary) -> String:
	var s := _n(mind, "temper", 0.5) * float(x.temper) + _n(mind, "nerve", 0.35) * float(x.nerve) \
			+ (_n(mind, "drunk", 0.25) if bool(x.drunk) else 0.0) + _n(mind, "fear", -0.6) * float(x.fear) \
			+ _n(mind, "respect", -0.3) * float(x.respect) + _n(mind, "liking", -0.2) * float(x.liking) \
			+ _n(mind, "heat", 0.2) * float(x.heat) + _n(mind, "again", -0.12) * float(x.again) \
			+ _n(mind, "noise", 0.15) * (roll * 2.0 - 1.0)
	if deed == &"calm":
		s += _n(mind, "calm", -0.1)
	if threat:
		s += _n(mind, "threat", -0.45) + _n(mind, "threat_nerve", 0.3) * float(x.nerve)
	var at: Dictionary = mind.get("at", {})
	if s < _n(at, "backs_off", 0.25):
		return "backs_off"
	if s < _n(at, "mouths_goes", 0.42):
		return "mouths_goes"
	if s < _n(at, "mouths_stays", 0.6):
		return "mouths_stays"
	return "escalates"


## Harlan says `line` (a key of `word.lines`) to the happening by him: a deed to its nearest man, heard by all in
## earshot; his answer played out. Returns {line, to, answer, how} ({} with nobody to say it to).
func word(p: Node3D, line: String, threat := false) -> Dictionary:
	var h := near(p)
	if h.is_empty():
		return {}
	var pid := man_of(h, p)
	if h.get("night", false) and line == "fetch_him":
		return hp.strangers.night.fetch(p)  # (his friends at the jail, #2292)
	var pays: bool = line == "pay_up" and String(h.kind) == "dispute"
	if pays:  # (said to the man who owes, wherever he stands)
		pid = hp.money.debtor_of(StringName(h.a), StringName(h.b))
		if pid == &"":
			return {}
	var m := folk.folk_man(pid)
	if m == null:
		return {}
	var lines: Dictionary = _wd().get("lines", {})
	var deed := StringName(String((lines.get(line, {}) as Dictionary).get("deed", "order")))
	Events.deed.emit(p, &"threat" if threat else deed, m, p.global_position)
	var ans := answer_of(mind_of(pid, h), deed, threat, hp.rng.randf(), hp.strangers.night.mind() if h.get("night", false) else _wd().get("mind", {}))
	h["words"] = int(h.get("words", 0)) + 1
	var out := {"line": line, "to": String(pid), "answer": ans, "how": ""}
	hp.log.append(["word", line, String(pid), ans, threat])
	if pays and ans in ["backs_off", "mouths_goes"]:
		out["paid"] = _pays(h, pid, p, ans == "mouths_goes")
		return out
	# (A man who's come over about last night isn't told to mind his business, nor tells Harlan to: his own words, #2256.)
	var over: bool = h.kind == "comeback"
	var said := "tomorrow.back.word." if over else "happen.word."
	match ans:
		"backs_off":
			hp._say(pid, said + "backs_off", &"", {}, true, p if over else null)
			_end(h, "settled", p, "quick")
		"mouths_goes":
			hp._say(pid, said + "mouths_goes", &"", {}, true, p if over else null)
			h["went"] = String(pid)
			_end(h, "went", p, "quick")
		"mouths_stays":
			hp._say(pid, said + "mouths_stays", &"", {}, true, p if over else null)
			h.stayed = true
			h.heat = maxf(float(h.heat) - _n(_wd(), "stay_cool", 0.25), 0.0)
			if h.kind == "fight" and h.get("phase") == "square":
				h.t = 0.0  # (squaring off all over again)
		"escalates":
			if h.kind == "strangers" and hp.strangers.answers(ans, pid, p):
				out.how = "gun"  # (it's in his hand already, #2286)
			else:
				out.how = escalate(h, pid, p)
	return out


## Told to pay (#2206): he pays what he owes as far as his pocket goes (`sour`: with a word to go with it), and
## the quarrel's over; with nothing on him he says so, and it's settled all the same. The man paid thanks the
## deputy (regard `got_his_money`, his alone; the man who paid `made_to_pay`); the town hears who paid whom. Returns the cents paid.
func _pays(h: Dictionary, owes: StringName, p: Node3D, sour: bool) -> int:
	var to := StringName(h.b) if owes == StringName(h.a) else StringName(h.a)
	var due := hp.money.debt(owes, to)
	var n := hp.money.settle(owes, to)
	var sum := {"sum": TownMoney.words(n if n > 0 else due)}
	if n <= 0:
		hp._say(owes, "happen.debt.broke", to, sum, true)
		_end(h, "settled", p, "quick")
		hp.tomorrow.debt_note(owes, to, "broke")
		return 0
	hp._say(owes, "happen.debt.pays.part" if n < due else ("happen.debt.pays.sour" if sour else "happen.debt.pays"), to, sum, true)
	hp._later.append([2.2, func() -> void:
		if is_instance_valid(p):
			hp._say(to, "happen.debt.thanks" if n >= due else "happen.debt.thanks.part", owes, sum, true, p)])
	hp.running.erase(h)
	_release([StringName(h.a), StringName(h.b)])
	paid_over(owes, to, n, h.at, p, "quick", String(h.over))
	return n


## `n` cents paid `to` by the man who `owes` them, Harlan's doing (`by` "quick" the word, "reply" what he'd heard,
## #2248): the two men's regard, the town's news, the grudge, the history.
func paid_over(owes: StringName, to: StringName, n: int, at: Vector3, p: Node3D, by: String, over := "debt") -> void:
	var mt := folk.folk_man(to)
	var mo := folk.folk_man(owes)
	if folk.regard != null:
		if mt != null:
			folk.regard.saw_harlan("got_his_money", at, p, mt, [], true)
		if mo != null:
			folk.regard.saw_harlan("made_to_pay", at, p, mo, [], true)
	if folk.news != null and mt != null and mo != null:
		folk.news.happen(&"paid_up", mo, mt, at, TownMoney.words(n), [mo, mt], [mo, mt], p)
	grudge(owes, to)
	hp.tomorrow.debt_note(owes, to, "part", n)
	hp.history.append({"day": folk.town_day(), "h": snappedf(folk.hour(), 0.01), "kind": "dispute", "end": "paid", "by": by,
			"who": String(owes), "whom": String(to), "over": over, "harlan": true, "cents": n})
	hp.log.append(["dispute_end", "paid", by, String(owes), String(to), n])


## He escalates at Harlan: a hand to his gun (he carries one, nerve over `gun_nerve`), a swing (hot or drunk), else a
## shove; a dispute he was in comes to fists.
func escalate(h: Dictionary, pid: StringName, p: Node3D) -> String:
	var x := mind_of(pid, h)
	var how := "shove"
	if folk._person(pid).has("gun") and float(x.nerve) >= _n(_wd(), "gun_nerve", 0.7):
		how = "gun"
	elif float(x.temper) >= _n(_wd(), "swing_temper", 0.75) or bool(x.drunk):
		how = "swing"
	h.escalated = how
	hp._say(pid, "tomorrow.back.swings" if h.kind == "comeback" and how != "gun" else "happen.word.escalates." + how, &"", {}, true)
	var m := folk.folk_man(pid)
	if h.kind == "comeback" and how != "gun":  # (his friend's in it with him, #2256)
		hp.tomorrow._fight(h, p, pid)
		hp.log.append(["escalates", how, String(pid)])
		return how
	match how:
		"gun":
			Events.deed.emit(m, &"hand_to_gun", p, m.global_position)
		"swing", "shove":
			_at_harlan(m, p, how == "swing")
	if h.kind == "dispute":
		var c := {"a": h.a, "b": h.b, "over": h.over}
		hp._end_dispute(h, "words", null)
		# (Never a fist fight with a woman, #2206: the section hand squared up to the saloon woman over his four
		# dollars. He's turned on the deputy; the quarrel's over.)
		if how != "gun" and hp.is_free(StringName(c.a)) and hp.is_free(StringName(c.b)) \
				and not is_woman(StringName(c.a)) and not is_woman(StringName(c.b)):
			start_fight(c)
	elif h.kind == "comeback":
		hp.tomorrow.end_back(h, "gun", null)
	hp.log.append(["escalates", how, String(pid)])
	return how


## He shoves Harlan (`swing`: a fist to the head): the push on him, the deed (TownLaw, the room).
func _at_harlan(m: HumanBody, p: Node3D, swing: bool) -> void:
	if swing and Try.on(&"brawl") and TryBrawl.town_at_harlan(m, p):
		return  # `try brawl` (#2141): he squares up and swings by its timing; your guard can take it
	var dir := p.global_position - m.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	m.face(p.global_position + Vector3.UP * 1.5)
	if p is Player:
		var pl := p as Player
		pl.pushed(dir * (1.0 if swing else 1.6))
		if swing and pl.wounds != null:
			pl.wounds.physiology.blow(&"head", _n(_fd().get("punch", {}), "joules", 45.0), hp.rng)
			pl.add_look(Vector2(hp.rng.randf_range(-6.0, 6.0), hp.rng.randf_range(-4.0, 2.0)))
			pl.wounds.say("He hits you.", 1.5)
	Events.deed.emit(m, &"hit_fist" if swing else &"shove", p, p.global_position + Vector3.UP * 1.4)
	Events.noise.emit(p.global_position, 8.0, &"scuffle", m)


func _end(h: Dictionary, how: String, p: Node3D, by: String) -> void:
	match String(h.kind):
		"pester":
			end_pester(h, how, p, by)
		"fight":
			end_fight(h, how, p, by)
		"stay":
			end_stay(h, how, p, by)
		"comeback":
			hp.tomorrow.end_back(h, how, p, by)
		"strangers":
			hp.strangers.end(how, p)
		_:
			hp._end_dispute(h, "settled" if how == "settled" else "went", p, by)
