extends TestCase
## Trouble you step into (#2038, TownTrouble, QuickWord), on the social lab's town (the game's ValleyFolk, TownNews,
## TownRegard, TownLaw on tokens, no bodies), each rule once:
## - the quick word's line fits the moment (nothing, pestering, squaring off, fists, a man who stayed or squared up
##   to you), and a second tap swaps it;
## - every answer is reachable from the man's nerve, temper, drink and opinion of you (a threat cools a hot man);
## - pestering starts, she answers by her own nerve, the barkeep calls across, settled by the word, left alone he
##   shoves her (or a woman of nerve sees him off); the word escalated: he shoves you;
## - a fist fight squares off, comes to fists, a ring gathers, a man goes down and off to the doctor's; the winner G
##   takes; broken up by the word or by standing between; a dispute escalated comes to fists;
## - nothing starts while a scene holds the town; a grudge kept makes a later dispute.

const Run := preload("res://experiments/social_lab/lab_run.gd")

var t: RefCounted
var _scene: SceneHold


func after_each() -> void:
	StoryState.clear("nolaw.deputy")
	if _scene != null:
		SceneHold.live.erase(_scene)
		_scene.free()
		_scene = null
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


func _saloon(h := 19.5) -> TownHappenings:
	t = Run.make(11, self)
	t.set_clock(2, h)
	t.place_all()
	if t.areas.has("hall:saloon"):
		t.you = (t.areas["hall:saloon"] as Dictionary).duplicate()
		t.harlan.position = t.you.pos + Vector3(0.0, 0.0, 30.0)
	return t.folk.happen


## A free man of temper at the bar and the saloon girl, put 3 m apart.
func _pester_pair(hp: TownHappenings) -> Array[StringName]:
	var tr := hp.trouble
	var w := &"saloon_girl"
	if not hp.is_free(w):
		return []
	for pid: StringName in t.folk.people.keys():
		if pid == w or not hp.is_free(pid) or tr.is_woman(pid):
			continue
		var doing := String(t.folk.block_now(t.folk._person(pid), t.folk.hour()).get("do", ""))
		if tr._pester_man(pid, doing):
			t._token(pid).position = t._token(w).position + Vector3(3.0, 0.0, 0.0)
			return [pid, w]
	return []


## Two free men with a friction, 2 m apart.
func _fight_pair(hp: TownHappenings) -> Array[StringName]:
	var ids: Array = t.folk.people.keys()
	ids.sort()
	for a: StringName in ids:
		for b: StringName in ids:
			if String(a) >= String(b) or not hp.is_free(a) or not hp.is_free(b) or hp.trouble.is_woman(a) or hp.trouble.is_woman(b):
				continue
			var da := String(t.folk.block_now(t.folk._person(a), t.folk.hour()).get("do", ""))
			var db := String(t.folk.block_now(t.folk._person(b), t.folk.hour()).get("do", ""))
			if hp.friction(a, b, da, db) != "":
				t._token(b).position = t._token(a).position + Vector3(2.0, 0.0, 0.0)
				return [a, b]
	return []


## Every answer to the word made `ans` (the mind's steps moved so the roll can't miss).
func _answers(hp: TownHappenings, ans: String) -> void:
	var at: Dictionary = (hp.d.word.mind as Dictionary).at
	match ans:
		"backs_off":
			at.backs_off = 99.0
		"mouths_goes":
			at.backs_off = -99.0
			at.mouths_goes = 99.0
		"mouths_stays":
			at.backs_off = -99.0
			at.mouths_goes = -99.0
			at.mouths_stays = 99.0
		_:
			at.backs_off = -99.0
			at.mouths_goes = -99.0
			at.mouths_stays = -99.0


func _run(hp: TownHappenings, s: float) -> void:
	for i in int(s * 60.0):
		hp.step(1.0 / 60.0, t.harlan)


func _said(prefix: String) -> Array:
	return (t.folk.heard as Array).filter(func(e: Array) -> bool: return String(e[1]).begins_with(prefix))


func _record(verb: StringName) -> Dictionary:
	for i in range(t.folk.news.records.size() - 1, -1, -1):
		if t.folk.news.records[i].get("happen", &"") == verb:
			return t.folk.news.records[i]
	return {}


func test_the_word_fits_the_moment() -> void:
	var hp := _saloon()
	var tr := hp.trouble
	check_eq(tr.options(t.harlan), ["enough"], "nothing going on: the general stop")
	var pw := _pester_pair(hp)
	check(pw.size() == 2 and hp.start("pester", pw), "a man pesters the saloon girl (%s)" % [pw])
	if hp.running.is_empty():
		return
	var h: Dictionary = hp.running[0]
	t.harlan.position = (h.at as Vector3) + Vector3(3.0, 0.0, 0.0)
	check_eq(tr.options(t.harlan), ["leave_it", "get_out"], "someone bothering another: Leave it.")
	check_eq(tr.man_of(h, t.harlan), pw[0], "said to him, never to her")
	h.stayed = true
	check_eq(tr.options(t.harlan)[0], "get_out", "a man who stayed: Get out.")
	h.escalated = "shove"
	check_eq(tr.options(t.harlan)[0], "easy", "a man squared up to you: Easy.")
	t.harlan.position = (h.at as Vector3) + Vector3(30.0, 0.0, 0.0)
	check_eq(tr.options(t.harlan), ["enough"], "out of earshot: nothing to step into")
	tr.end_pester(h, "broken", null)
	var ab := _fight_pair(hp)
	check(ab.size() == 2 and hp.start("fight", ab), "two men square off (%s)" % [ab])
	if hp.running.is_empty():
		return
	h = hp.running[0]
	t.harlan.position = (h.at as Vector3) + Vector3(3.0, 0.0, 0.0)
	check_eq(tr.options(t.harlan), ["break_it_up", "easy"], "squaring off: Break it up., or Easy.")
	h.phase = "fists"
	check_eq(tr.options(t.harlan), ["break_it_up", "enough"], "fists: Break it up.")
	# QuickWord: two fit, the first shown; a tap in the window swaps; said when it closes.
	var qw := QuickWord.new(null)
	qw.trouble = tr
	qw.player = t.harlan as Player
	_answers(hp, "mouths_stays")
	qw.tap()
	check(qw.window > 0.0 and qw.offered[qw.shown] == "break_it_up", "the first line shown, waiting on a second tap")
	qw.tap()
	check_eq(qw.offered[qw.shown], "enough", "a second tap swaps it")
	qw.step(0.5)
	check(qw.last.is_empty(), "not said yet")
	qw.step(1.0)
	check(qw.last.get("line") == "enough" and qw.last.get("answer") == "mouths_stays", "said when the window closed: %s" % qw.last)
	check(bool(h.stayed) and hp.running.has(h), "he stayed, and it goes on")


func test_every_answer_is_reachable() -> void:
	var hp := _saloon()
	var mind: Dictionary = hp.d.word.mind
	var calm := {"nerve": 0.2, "temper": 0.2, "drunk": false, "fear": 0.3, "respect": 0.3, "liking": 0.2, "heat": 0.0, "again": 0}
	var mid := {"nerve": 0.5, "temper": 0.5, "drunk": false, "fear": 0.0, "respect": 0.0, "liking": 0.0, "heat": 0.3, "again": 0}
	var sore := {"nerve": 0.5, "temper": 0.6, "drunk": false, "fear": 0.0, "respect": 0.0, "liking": 0.0, "heat": 0.3, "again": 0}
	var hot := {"nerve": 0.9, "temper": 0.9, "drunk": true, "fear": 0.0, "respect": -0.3, "liking": -0.3, "heat": 0.8, "again": 0}
	check_eq(TownTrouble.answer_of(calm, &"order", false, 0.5, mind), "backs_off", "a mild sober man who thinks well of you backs off")
	check_eq(TownTrouble.answer_of(mid, &"order", false, 0.1, mind), "mouths_goes", "a middling man mouths off and goes")
	check_eq(TownTrouble.answer_of(sore, &"order", false, 0.5, mind), "mouths_stays", "a sore one mouths off and stays")
	check_eq(TownTrouble.answer_of(hot, &"order", false, 0.5, mind), "escalates", "a hot drunk one escalates")
	check(TownTrouble.answer_of(sore, &"order", true, 0.5, mind) in ["backs_off", "mouths_goes"], "a gun out cools the sore man")
	check_eq(TownTrouble.answer_of(hot, &"order", true, 0.5, mind), "escalates", "but not the hot drunk one")
	var again := sore.duplicate()
	again.again = 2
	check(TownTrouble.answer_of(again, &"order", false, 0.5, mind) != "escalates", "told twice, he's less for it")
	var feared := sore.duplicate()
	feared.fear = 0.8
	check_eq(TownTrouble.answer_of(feared, &"order", false, 0.5, mind), "backs_off", "a man who fears you backs off")
	# The same man, the same roll: the same answer (seedable); the roll can tip him.
	check_eq(TownTrouble.answer_of(mid, &"calm", false, 0.3, mind), TownTrouble.answer_of(mid, &"calm", false, 0.3, mind), "the same each time")


func test_pestering_she_answers_by_her_nerve_and_he_shoves_her_left_alone() -> void:
	var hp := _saloon()
	var pw := _pester_pair(hp)
	check(pw.size() == 2, "a man and the saloon girl in the saloon")
	if pw.size() < 2:
		return
	StoryState.set_fact("nolaw.deputy", true)
	check(hp.start("pester", pw), "it starts")
	var h: Dictionary = hp.running[0]
	check(t.folk.state[pw[0]] == &"called" and t.folk.state[pw[1]] == &"called", "both held from their day (her too)")
	check(not _said("happen.pester.0").is_empty(), "he starts in on her")
	_run(hp, 0.5 * float(hp.d.pester.rise_s))
	check(int(h.stage) >= 1, "rising (heat %.2f)" % float(h.heat))
	check(hp.log.any(func(e: Array) -> bool: return e[0] == "moved_off"), "she (nerve 0.6) moves off: %s" % [hp.log.slice(-6)])
	check(not _said("happen.pester.her").is_empty(), "she answers him in her own words")
	if t.folk.state.get(&"barkeep") == &"in":
		check(not _said("happen.pester.barkeep").is_empty(), "the barkeep calls across")
	_run(hp, float(hp.d.pester.rise_s))
	check(hp.running.is_empty(), "it came to its height")
	var e: Dictionary = hp.history[-1]
	check(e.kind == "pester" and e.end == "shoved_her", "left alone he shoves her: %s" % e)
	check(hp.log.any(func(x: Array) -> bool: return x[0] == "shove" and x[1] == String(pw[0]) and x[2] == String(pw[1])), "the shove itself")
	var r := _record(&"pester")
	check(not r.is_empty() and t.folk.news.version_of(pw[0], int(r.id)).is_empty(), "news, and he doesn't tell it on himself")
	check(not t.folk.news.version_of(pw[1], int(r.id)).is_empty(), "she holds it")
	var said: String = t.folk.news.line_of(pw[1], int(r.id))
	check(said != "" and not "{" in said and said.contains("me"), "she tells it: %s" % said)
	check(hp.grudges.has("%s>%s" % [pw[0], pw[1]]), "a grudge kept")
	# A woman of nerve sees him off herself.
	t.folk.state[pw[0]] = &"in"
	t.folk.state[pw[1]] = &"in"
	hp.d.pester.off_nerve = 0.5
	hp.start("pester", pw)
	_run(hp, 1.6 * float(hp.d.pester.rise_s))
	check(hp.history[-1].end == "she_did", "a woman of nerve sees him off: %s" % hp.history[-1])


func test_pestering_the_word_settles_it_or_he_squares_up_to_you() -> void:
	var hp := _saloon()
	var pw := _pester_pair(hp)
	if pw.size() < 2:
		check(false, "a pair")
		return
	hp.start("pester", pw)
	var h: Dictionary = hp.running[0]
	t.harlan.position = (h.at as Vector3) + Vector3(3.0, 0.0, 0.0)
	var respect := float(t.folk.regard.opinions(pw[1]).respect)
	_answers(hp, "backs_off")
	var w := hp.trouble.word(t.harlan, "leave_it")
	check(w.get("answer") == "backs_off" and w.get("to") == String(pw[0]), "Leave it., to him: %s" % w)
	check(hp.running.is_empty() and hp.history[-1].end == "settled" and hp.history[-1].by == "quick", "settled by the word: %s" % hp.history[-1])
	check(not _said("happen.word.backs_off").is_empty() and not _said("happen.pester.her.thanks").is_empty(), "he backs off; she says so")
	check(not _record(&"pester_stopped").is_empty(), "the news: stopped")
	check(float(t.folk.regard.opinions(pw[1]).respect) >= respect, "she thinks no less of you")
	# Again; he mouths off and goes.
	t.folk.state[pw[0]] = &"in"
	t.folk.state[pw[1]] = &"in"
	hp.start("pester", pw)
	_answers(hp, "mouths_goes")
	check(hp.trouble.word(t.harlan, "get_out").get("answer") == "mouths_goes", "mouths off")
	check(hp.history[-1].end == "went" and t.folk.state[pw[0]] in [&"going", &"out"], "and goes: %s" % t.folk.state[pw[0]])
	# Again; he squares up to you: a shove.
	t.folk.state[pw[0]] = &"in"
	t.folk.state[pw[1]] = &"in"
	t._token(pw[0]).position = t._token(pw[1]).position + Vector3(1.0, 0.0, 0.0)
	hp.start("pester", pw)
	h = hp.running[0]
	_answers(hp, "escalates")
	(t.harlan as Player).push_v = Vector3.ZERO
	var e := hp.trouble.word(t.harlan, "leave_it")
	check(e.get("answer") == "escalates" and e.get("how") in ["shove", "swing", "gun"], "he escalates: %s" % e)
	check(hp.running.has(h) and String(h.escalated) != "", "and it's still on, him squared up to you")
	if e.get("how") != "gun":
		check((t.harlan as Player).push_v.length() > 0.5, "you're shoved back")
	# A drawn gun then cows him.
	Events.deed.emit(t.harlan, &"draw", null, t.harlan.position)
	hp.step(1.0 / 60.0, t.harlan)
	check(hp.running.is_empty() and hp.history[-1].end == "cowed", "a gun out cows him: %s" % hp.history[-1])


func test_a_fist_fight_comes_to_fists_and_a_man_goes_down() -> void:
	var hp := _saloon()
	var ab := _fight_pair(hp)
	check(ab.size() == 2, "two men with a friction")
	if ab.size() < 2:
		return
	StoryState.set_fact("nolaw.deputy", true)
	check(hp.start("fight", ab), "they square off")
	var h: Dictionary = hp.running[0]
	check(not _said("happen.fight.0").is_empty(), "words first")
	_run(hp, float(hp.d.fight.square_s) + 1.0)
	check(h.phase == "fists", "then fists")
	check(hp.log.any(func(e: Array) -> bool: return e[0] == "punch"), "blows")
	var crowd: Array = h.crowd
	for pid: StringName in crowd:
		check(t.folk.state[pid] == &"called", "%s comes to watch" % pid)
	_run(hp, 30.0)
	check(hp.running.is_empty(), "over")
	var e: Dictionary = hp.history[-1]
	check(e.kind == "fight" and e.end == "down" and e.has("loser"), "a man down: %s" % e)
	for pid: StringName in crowd:
		check(t.folk.state[pid] != &"called", "%s back to his evening" % pid)
	var r := _record(&"fist_fight")
	check(not r.is_empty(), "the news")
	if not r.is_empty():
		check(t.folk.news.line_of(ab[0], int(r.id)) != "" or t.folk.news.line_of(ab[1], int(r.id)) != "", "told")
	var winner := StringName(String(hp.history[-1].who if hp.history[-1].who != e.loser else hp.history[-1].whom))
	check(hp.fighters.has(String(winner)), "the winner is the law's to take today")
	check(hp.grudges.has("%s>%s" % [e.loser, winner]), "the loser holds a grudge")
	_run(hp, float(hp.d.fight.after_s) + 1.0)
	check(hp.log.any(func(x: Array) -> bool: return x[0] == "to_doctor" and x[1] == String(e.loser)), "the loser off to the doctor's")
	# A grudge makes a dispute between them later.
	check_eq(hp.friction(StringName(String(e.loser)), winner, "", ""), "grudge", "a grudge between them now")


func test_a_fight_broken_up_by_the_word_or_by_standing_between() -> void:
	var hp := _saloon()
	var ab := _fight_pair(hp)
	if ab.size() < 2:
		check(false, "a pair")
		return
	hp.start("fight", ab)
	var h: Dictionary = hp.running[0]
	t.harlan.position = (h.at as Vector3) + Vector3(4.0, 0.0, 0.0)
	_answers(hp, "backs_off")
	check(hp.trouble.word(t.harlan, "break_it_up").get("answer") == "backs_off", "Break it up.")
	check(hp.history[-1].end == "settled" and not _record(&"fight_stopped").is_empty(), "broken up, the news has it")
	for pid: StringName in ab:
		t.folk.state[pid] = &"in"
	hp.start("fight", ab)
	h = hp.running[0]
	t.harlan.position = h.at
	hp.step(1.0 / 60.0, t.harlan)
	check(hp.running.size() == 1, "begun where you stood (#2206), it doesn't end at once")
	t.harlan.position = (h.at as Vector3) + Vector3(4.0, 0.0, 0.0)
	hp.step(1.0 / 60.0, t.harlan)
	t.harlan.position = h.at
	hp.step(1.0 / 60.0, t.harlan)
	check(hp.running.is_empty() and hp.history[-1].by == "between", "stepped between them: %s" % hp.history[-1])
	# A dispute whose man escalates at the word comes to fists.
	for pid: StringName in ab:
		t.folk.state[pid] = &"in"
	check(hp.start("dispute", ab), "a dispute")
	t.harlan.position = (hp.running[0].at as Vector3) + Vector3(4.0, 0.0, 0.0)
	_answers(hp, "escalates")
	var w := hp.trouble.word(t.harlan, "break_it_up")
	check(w.get("answer") == "escalates", "he won't have it")
	if w.get("how") != "gun":
		check(hp.running.size() == 1 and hp.running[0].kind == "fight", "the dispute comes to fists: %s" % [hp.running.map(func(x: Dictionary) -> String: return x.kind)])


func test_the_winner_taken_by_g() -> void:
	var hp := _saloon()
	var ab := _fight_pair(hp)
	if ab.size() < 2:
		check(false, "a pair")
		return
	StoryState.set_fact("nolaw.deputy", true)
	hp.start("fight", ab)
	_run(hp, float(hp.d.fight.square_s) + 30.0)
	var e: Dictionary = hp.history[-1]
	check(e.end == "down", "a man down")
	var winner := StringName(String(e.who if e.who != e.get("loser", "") else e.whom))
	var m: HumanBody = t._token(winner)
	# Faced, close: G's words are on him.
	t.harlan.position = m.position + Vector3(0.0, 0.0, 2.0)
	t.harlan.look_at(m.position + Vector3.UP * 1.3)
	(t.harlan as Player).camera.global_transform = t.harlan.global_transform.translated_local(Vector3.UP * 1.6)
	(t.harlan as Player).camera.look_at(m.position + Vector3.UP * 1.3)
	var f := hp.fighter_in_front(t.harlan as Player)
	check(f == m, "the winner faced: %s" % f)
	if f != null:
		check(hp.shout_words(t.harlan).contains("coming with me"), "G's word: %s" % hp.shout_words(t.harlan))
		check(hp.shouted(t.harlan) and t.folk.law.taking(winner), "taken, walked in")


func test_nothing_starts_under_a_scene_and_the_day_plans_the_new_kinds() -> void:
	var hp := _saloon()
	var pw := _pester_pair(hp)
	if pw.size() < 2:
		check(false, "a pair")
		return
	_scene = SceneHold.new()
	SceneHold.live.append(_scene)
	hp.due.clear()
	hp.planned_day = t.folk.town_day()
	hp.due.append({"kind": "pester", "h": t.folk.hour() - 0.1, "tries": 0})
	hp._look = 0.0
	hp.step(1.0 / 60.0, t.harlan)
	check(hp.running.is_empty(), "a scene holds the town: nothing starts")
	SceneHold.live.erase(_scene)
	# (#2078) A hold of chairs alone (the card table's while a hand plays) holds its chairs, not the town.
	var chairs_only := SceneHold.new()
	chairs_only.chairs.append(KitProp.new())
	SceneHold.live.append(chairs_only)
	hp.due[0].erase("next")
	hp._look = 0.0
	hp.step(1.0 / 60.0, t.harlan)
	SceneHold.live.erase(chairs_only)
	(chairs_only.chairs[0] as KitProp).free()
	chairs_only.free()
	check(hp.running.size() == 1 and hp.running[0].kind == "pester", "free of scenes (the card table's chairs held), it starts: %s" % [hp.log.slice(-3)])
	# Over forty days the new kinds come up, never more than the cap a day.
	var kinds := {}
	for day in range(2, 42):
		hp.due.clear()
		var p := hp.plan(day)
		# (the house's own, a man who won't go, is planned outside the cap, #2206: its own test below)
		# (the last hour's own, #2238, the same: test_last_hour's)
		# (a payday has its own cap, and its debts asked for outside it, #2206: test_town_money's)
		var cap := int(hp.d.payday.max_a_day) if Calendar.is_payday(day) else int(hp.d.max_a_day)
		check(p.filter(func(x: Dictionary) -> bool: return x.kind != "stay" and not x.has("with") and not x.has("late")).size() <= cap, "at most the day's cap")
		for x: Dictionary in p:
			kinds[x.kind] = true
	check(kinds.has("pester") and kinds.has("fight"), "both come up: %s" % kinds)



## #2038's red: a happening running into No Law's card scene and through a sleep's save. What's running stops
## quietly when a scene takes the town, on No Law's first night (its murder to come) nothing starts, and the hours
## passing (a sleep) end it with its men back to their day, nobody left `called` in a save.
func test_what_runs_stands_aside_for_a_scene_no_laws_night_and_a_sleep() -> void:
	var hp := _saloon()
	var pw := _pester_pair(hp)
	if pw.size() < 2:
		check(false, "a pair")
		return
	hp.due.clear()
	hp.planned_day = t.folk.town_day()
	check(hp.start("pester", pw), "it starts")
	_scene = SceneHold.new()
	SceneHold.live.append(_scene)
	hp.step(1.0 / 60.0, t.harlan)
	check(hp.running.is_empty(), "a scene takes the town: it stops (%s)" % [hp.log.slice(-2)])
	for pid: StringName in pw:
		check_eq(t.folk.state.get(pid), &"in", "%s let go back to his day" % pid)
	check(hp.history.is_empty() or String(hp.history[-1].get("end", "")) == "broken", "quietly: no news, no grudge (%s)" % [hp.history.slice(-1)])
	check(hp.grudges.is_empty(), "no grudge kept")
	SceneHold.live.erase(_scene)
	# No Law's first night, its murder still to come: nothing starts, whether it plays itself or not.
	var md: Dictionary = t.folk._murder_data
	t.folk._murder_data = {"earliest": 20.0, "until": 2.0}
	t.set_clock(2, 21.0)
	hp.due.clear()
	hp.due.append({"kind": "pester", "h": t.folk.hour() - 0.1, "tries": 0})
	hp._look = 0.0
	hp.step(1.0 / 60.0, t.harlan)
	check(hp.running.is_empty(), "No Law's night: nothing starts")
	StoryState.set_fact("nolaw.murder", true)
	hp.due[0].erase("next")
	hp._look = 0.0
	hp.step(1.0 / 60.0, t.harlan)
	check(hp.running.size() == 1, "its murder done, the town's free again: %s" % [hp.log.slice(-3)])
	StoryState.clear("nolaw.murder")
	t.folk._murder_data = md
	# A sleep: the hours pass (ValleyFolk._on_hours_passed's call; the valley's test_sleep has the whole of it), it
	# ends, nobody's left called.
	hp.stand_aside("hours")
	check(hp.running.is_empty(), "the hours passed: it's over")
	for pid: StringName in t.folk.state:
		check(t.folk.state[pid] != &"called", "%s not left called for the save" % pid)
	check(hp.log.any(func(e: Array) -> bool: return e[0] == "stood_aside" and e[1] == "hours"), "stood aside for the hours")


func test_a_man_who_stays_keeps_at_it_slower() -> void:
	var hp := _saloon()
	var pw := _pester_pair(hp)
	if pw.size() < 2:
		check(false, "a pair")
		return
	hp.start("pester", pw)
	var h: Dictionary = hp.running[0]
	t.harlan.position = (h.at as Vector3) + Vector3(5.0, 0.0, 0.0)
	_answers(hp, "mouths_stays")
	check(hp.trouble.word(t.harlan, "leave_it").get("answer") == "mouths_stays", "he stays")
	var heat := float(h.heat)
	t.harlan.position = (h.at as Vector3) + Vector3(30.0, 0.0, 0.0)
	_run(hp, 10.0)
	check(float(h.heat) > heat and float(h.heat) - heat < 10.0 / float(hp.d.pester.rise_s), "rising again, slower (%.3f -> %.3f)" % [heat, float(h.heat)])
	_run(hp, 3.0 * float(hp.d.pester.rise_s))
	check(hp.running.is_empty(), "and it comes to its end, never stuck")


# --- A man who won't go, and being asked (#2206) -----------------------------------------------------------

## A free man at his drink, made drunk, and the house's man at his counter.
func _stay_pair(hp: TownHappenings) -> Array[StringName]:
	var ids: Array = t.folk.people.keys()
	ids.sort()
	for pid: StringName in ids:
		if pid == &"barkeep" or not hp.is_free(pid) or hp.trouble.is_woman(pid):
			continue
		if String(t.folk.block_now(t.folk._person(pid), t.folk.hour()).get("do", "")) == "drink":
			t.folk.folk_man(pid).set_meta(&"drunk", true)
			t._token(pid).position = t._token(&"barkeep").position + Vector3(3.0, 0.0, 0.0)
			return [pid, &"barkeep"]
	return []


func test_a_man_who_wont_go_the_house_asks_the_deputy() -> void:
	var hp := _saloon(21.75)
	var tr := hp.trouble
	var ab := _stay_pair(hp)
	check(ab.size() == 2, "a man at his drink and the barkeep at his counter")
	if ab.size() < 2:
		return
	check(tr.cast("stay").get("b") == &"barkeep", "cast from who's there: %s" % [tr.cast("stay")])
	check(hp.start("stay", ab), "it starts")
	var h: Dictionary = hp.running[0]
	check(not _said("happen.stay.0").is_empty(), "the barkeep tells him he's had his last")
	check(t.folk.state[ab[0]] == &"in", "he stays at his drink (G can still walk him in)")
	# No badge: nobody's asked.
	t.harlan.position = t._token(&"barkeep").position + Vector3(0.0, 0.0, 4.0)
	_run(hp, float(hp.d.stay.say_s) + 2.0)
	check(not bool(h.asked) and _said("happen.stay.ask").is_empty(), "no badge: not asked")
	check(not _said("happen.stay.man").is_empty(), "and the man has his say")
	# The badge on, in the room: asked, once.
	StoryState.set_fact("nolaw.deputy", true)
	_run(hp, 1.0)
	check(bool(h.asked), "the house asks the deputy: %s" % [hp.log.slice(-4)])
	_run(hp, 10.0)
	check_eq(_said("happen.stay.ask").size(), 1, "once")
	check(not "{" in String(_said("happen.stay.ask")[0][2]), "in words: %s" % _said("happen.stay.ask")[0][2])
	check_eq(tr.options(t.harlan), ["get_out", "easy"], "the word for it: Get out.")
	check_eq(tr.man_of(h, t.harlan), ab[0], "said to him, never to the house's man")
	check(bool(tr.mind_of(ab[0], h).drunk), "his answer's a drunk man's")
	# Seen out by the word: he goes, the thanks, the news, a grudge.
	_answers(hp, "mouths_goes")
	var w := tr.word(t.harlan, "get_out")
	check(w.get("answer") == "mouths_goes" and w.get("to") == String(ab[0]), "Get out., to him: %s" % w)
	check(hp.running.is_empty() and hp.history[-1].kind == "stay" and hp.history[-1].end == "went", "seen out: %s" % hp.history[-1])
	check(t.folk.state[ab[0]] in [&"going", &"out"], "and goes: %s" % t.folk.state[ab[0]])
	check(not _said("happen.stay.thanks").is_empty(), "the barkeep's thanks")
	var r := _record(&"seen_out")
	check(not r.is_empty() and t.folk.news.version_of(ab[0], int(r.id)).is_empty(), "news, and he doesn't tell it on himself")
	var told: String = t.folk.news.line_of(&"barkeep", int(r.id)) if not r.is_empty() else ""
	check(told != "" and not "{" in told, "the barkeep tells it: %s" % told)
	check(hp.grudges.has("%s>barkeep" % ab[0]), "a grudge kept against the house")


func test_asked_and_left_alone_the_house_sees_to_it_and_holds_it() -> void:
	var hp := _saloon(21.75)
	var ab := _stay_pair(hp)
	if ab.size() < 2:
		check(false, "a pair")
		return
	StoryState.set_fact("nolaw.deputy", true)
	hp.start("stay", ab)
	var h: Dictionary = hp.running[0]
	t.harlan.position = t._token(&"barkeep").position + Vector3(0.0, 0.0, 4.0)
	_run(hp, float(hp.d.stay.ask_s) + 1.0)
	check(bool(h.asked), "asked")
	var respect := float(t.folk.regard.opinions(&"barkeep").respect)
	_run(hp, float(hp.d.stay.rise_s) + 3.0)
	check(hp.running.is_empty() and hp.history[-1].end == "house", "left alone, the house sees to it: %s" % hp.history[-1])
	check(t.folk.state[ab[0]] in [&"going", &"out"], "he's put out: %s" % t.folk.state[ab[0]])
	check(float(t.folk.regard.opinions(&"barkeep").respect) < respect, "asked and stood by: the barkeep holds it")
	check(not _record(&"put_out").is_empty(), "the news: the house put him out itself")
	# Not asked (no badge): nothing held.
	StoryState.clear("nolaw.deputy")
	t.folk.state[ab[0]] = &"in"
	respect = float(t.folk.regard.opinions(&"barkeep").respect)
	hp.start("stay", ab)
	_run(hp, float(hp.d.stay.rise_s) + 10.0)
	check(hp.running.is_empty() and hp.history[-1].end == "house", "again, nobody asked: %s" % hp.history[-1])
	check_eq(float(t.folk.regard.opinions(&"barkeep").respect), respect, "nothing held against a man who wasn't asked")


func test_a_woman_pestered_asks_the_deputy_herself() -> void:
	var hp := _saloon()
	var pw := _pester_pair(hp)
	if pw.size() < 2:
		check(false, "a pair")
		return
	StoryState.set_fact("nolaw.deputy", true)
	hp.start("pester", pw)
	var h: Dictionary = hp.running[0]
	t.harlan.position = (h.at as Vector3) + Vector3(0.0, 0.0, 30.0)
	_run(hp, 0.5 * float(hp.d.pester.rise_s))
	check(int(h.stage) >= 1 and _said("happen.pester.her.ask").is_empty(), "the deputy's not by: nobody to ask")
	t.harlan.position = t._token(pw[1]).position + Vector3(0.0, 0.0, 5.0)
	_run(hp, 1.0)
	check_eq(_said("happen.pester.her.ask").size(), 1, "by her now: she asks him herself")
	var respect := float(t.folk.regard.opinions(pw[1]).respect)
	_run(hp, float(hp.d.pester.rise_s))
	check(hp.running.is_empty(), "left to its end")
	check_eq(_said("happen.pester.her.ask").size(), 1, "asked once")
	check(float(t.folk.regard.opinions(pw[1]).respect) < respect, "asked and stood by: she holds it")


func test_the_house_s_own_is_planned_late_and_outside_the_count() -> void:
	var hp := _saloon(13.0)
	var seen := 0
	for day: int in range(2, 30):
		hp.due.clear()
		var due := hp.plan(day)
		var stays := due.filter(func(x: Dictionary) -> bool: return x.kind == "stay")
		check(stays.size() <= 1, "one a day at most")
		var cap := int(hp.d.payday.max_a_day) if Calendar.is_payday(day) else int(hp.d.max_a_day)
		check(due.filter(func(x: Dictionary) -> bool: return x.kind != "stay" and not x.has("with") and not x.has("late")).size() <= cap, "the others keep their count")
		for x: Dictionary in stays:
			seen += 1
			check(float(x.h) >= float(hp.d.hours.stay[0]) and String(x.book).ends_with("+barkeep"), "late, a man at his drink and the house: %s" % x)
	check(seen > 3, "some nights there's a man who won't go (%d of 28)" % seen)


# --- True when it's said, and G for the man you're looking at (#2230) ------------------------------------------------

## Your eyes on `at` from where you stand.
func _look(at: Vector3) -> void:
	var p := t.harlan as Player
	var to := at - p.position
	p.rotation = Vector3(0.0, atan2(-to.x, -to.z), 0.0)
	p.camera.global_transform = Transform3D(p.global_basis, p.position + Vector3.UP * 1.6)
	p.camera.look_at(at + Vector3.UP * 1.3)


## Your head shaken at whatever you're looking at.
func _shake(hp: TownHappenings) -> void:
	var p := t.harlan as Player
	var yaw := p.rotation.y
	for i in 80:
		p.rotation.y = yaw + deg_to_rad(14.0) * sin(float(i) / 60.0 * TAU * 2.0)
		hp.step(1.0 / 60.0, t.harlan)
		if hp.running.is_empty():
			break
	p.rotation.y = yaw


## "I had him. But thank you", to a deputy stuck 5 m off who'd looked about the room.
func test_a_shake_of_the_head_is_at_them_or_its_nothing() -> void:
	var hp := _saloon()
	var pw := _pester_pair(hp)
	if pw.size() < 2:
		check(false, "a pair")
		return
	StoryState.set_fact("nolaw.deputy", true)
	hp.start("pester", pw)
	var at: Vector3 = hp.running[0].at
	t.harlan.position = at + Vector3(0.0, 0.0, 5.0)
	_look(at + Vector3(0.0, 0.0, 12.0))  # (your back to them)
	_shake(hp)
	check(not hp.running.is_empty() and _said("happen.pester.her.thanks").is_empty(), "a look about with your back to it settles nothing")
	_look(t._token(pw[0]).position)
	_shake(hp)
	check(hp.running.is_empty() and String(hp.history[-1].by) == "shake", "at him, it does (%s)" % [hp.history.slice(-1)])


## "I'll put you through that bar." and "Fine. Another time." from one man in one instant.
func test_a_man_climbs_down_after_his_threat_not_over_it() -> void:
	var hp := _saloon()
	var pw := _pester_pair(hp)
	if pw.size() < 2:
		check(false, "a pair")
		return
	hp.start("pester", pw)
	var man: HumanBody = t._token(pw[0])
	var threat := "I'll put you through that bar."
	hp._mouth[pw[0]] = t.folk._ran + Speech.seconds_of(threat)
	var queued := (t.folk._later as Array).size()
	hp._say(pw[0], "happen.cowed", pw[1])
	var late: Array = (t.folk._later as Array).slice(queued).filter(func(x: Array) -> bool: return x[1] == man)
	check(late.size() == 1 and float(late[0][0]) >= t.folk._ran + Speech.seconds_of(threat) + TownHappenings.CLIMB_BEAT_S - 0.01,
			"his climb-down's kept till the threat's out, and a beat (%s)" % [late])


## The night miner, who says "thee", with the loudmouth's "Evening, darlin'".
func test_a_man_with_his_own_way_of_putting_it_uses_it() -> void:
	var hp := _saloon()
	hp._say(&"night_miner", "happen.pester.0", &"saloon_girl")
	hp._say(&"loudmouth", "happen.pester.0", &"saloon_girl")
	var by := {}
	for e: Array in _said("happen.pester.0"):
		by[e[0]] = e
	check_eq(String((by.get("night_miner", ["", ""]) as Array)[1]), "happen.pester.0.by.night_miner", "the Cornishman's own words")
	check(not String((by.get("night_miner", ["", "", ""]) as Array)[2]).contains("darlin'"), "never the loudmouth's (%s)" % [by.get("night_miner")])
	check_eq(String((by.get("loudmouth", ["", ""]) as Array)[1]), "happen.pester.0.by.loudmouth", "and the loudmouth his")
	check(not TownScript.words("happen.pester.0").any(func(w: Variant) -> bool: return String(w.text if w is Dictionary else w).contains("darlin'")), "nobody else has it")


## G at Sarge took the miner beside him.
func test_g_is_for_the_man_youre_looking_at() -> void:
	var hp := _saloon()
	var law: TownLaw = t.folk.law
	var ids: Array = t.folk.people.keys().filter(func(id: StringName) -> bool: return hp.is_free(id) and not hp.trouble.is_woman(id) and not t.folk.news._is_story(id))
	ids.sort()
	if ids.size() < 2:
		check(false, "two free men")
		return
	StoryState.set_fact("nolaw.deputy", true)
	var sober: HumanBody = t._token(ids[0])
	var drunk: HumanBody = t._token(ids[1])
	drunk.set_meta(&"drunk", true)
	var here := Vector3(500.0, 0.0, 500.0)
	t.harlan.position = here
	sober.position = here + Vector3(0.0, 0.0, -2.5)
	drunk.position = here + Vector3(0.8, 0.0, -1.8)  # (nearer, and 24 degrees off to the side)
	_look(sober.position)
	check(TownLaw.faced(t.harlan, drunk, 4.0), "the drunk's in front of you too")
	check(law.drunk_in_front(t.harlan) == null and law.shout_words(t.harlan) == "", "looking at the other man: G doesn't take the drunk")
	_look(drunk.position)
	check(law.drunk_in_front(t.harlan) == drunk, "looking at him, it does (%s)" % law.drunk_in_front(t.harlan))


## "Tell him to pay." and "See him out for me?", and no key anyone could find for either.
func test_whats_asked_of_you_comes_with_its_keys() -> void:
	var hp := _saloon(21.75)
	var ab := _stay_pair(hp)
	if ab.size() < 2:
		check(false, "a man at his drink and the barkeep")
		return
	StoryState.set_fact("nolaw.deputy", true)
	t.harlan.position = t._token(&"barkeep").position + Vector3(0.0, 0.0, 4.0)
	hp.start("stay", ab)
	_run(hp, float(hp.d.stay.ask_s) + 1.0)
	var keys := hp.log.filter(func(x: Array) -> bool: return x[0] == "keys")
	check(bool(hp.running[0].asked) and keys.size() == 1, "asked, and told how to answer (%s)" % [keys])
	if not keys.is_empty():
		check(String(keys[0][2]).contains("Nod") and String(keys[0][2]).contains("T") and String(keys[0][2]).contains("Get out."), "a nod, or T and the word: %s" % keys[0][2])
