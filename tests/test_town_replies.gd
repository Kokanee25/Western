extends TestCase
## What Harlan overhears, he can use (#2248, TownReplies, Overheard's `lines`, config/replies.json), on the social lab's
## town (the game's ValleyFolk, happenings, money, regard and script on tokens; the line on the screen and the men
## walking are test_town_replies_valley.gd's):
## - Speech's `heard`: a line's key, a prefix, who said it, today, a list; false till Harlan's heard it, still so
##   through a save;
## - each reply is shut till its own line is heard (any other heard doesn't open it), open only to its own man, faced,
##   with no trouble by and no gun out;
## - each changes what its hearer does: the debt paid or had out early, the wagonwright's quarrel in front of the room,
##   the saloon woman off and holding it, Wiley's bread a theft to take him for or leave lie.

const Run := preload("res://experiments/social_lab/lab_run.gd")
const GIRL := &"saloon_girl"
const HAND := &"section_hand"
const WRIGHT := &"wagonwright"
const BOSS := &"shift_boss"
const WILEY := &"drifter"
const HIRAM := &"liveryman"

var t: RefCounted


func after_each() -> void:
	StoryState.clear()
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


## A payday evening (day 8, a Saturday), everyone at his spot, Harlan off in the street.
func _town(h := 20.0, day := 8) -> TownHappenings:
	t = Run.make(11, self)
	t.set_clock(day, h)
	t.place_all()
	t.harlan.position = Vector3(0.0, 0.0, 400.0)
	# (The lab's hall has one point for all its chairs: these six sit apart, as they do in the room.)
	var six := [GIRL, HAND, WRIGHT, BOSS, WILEY, HIRAM]
	for i in six.size():
		t._token(six[i]).position += Vector3(8.0 * i, 0.0, -40.0)
	var hp: TownHappenings = t.folk.happen
	hp.planned_day = t.folk.town_day()
	hp.due.clear()
	return hp


func _hear(key: String, by: StringName) -> void:
	Events.heard.emit(t._token(by), key)


## Harlan `m` metres from `pid`, looking at him.
func _face(pid: StringName, m := 2.0) -> void:
	var p := t.harlan as Player
	var at: Vector3 = t._token(pid).position
	p.position = at + Vector3(0.0, 0.0, m)
	p.rotation = Vector3.ZERO
	p.camera.global_transform = Transform3D(Basis.IDENTITY, p.position + Vector3.UP * 1.6)
	p.camera.look_at(at + Vector3.UP * 1.3)


func _open() -> Array:
	return t.folk.happen.replies.options(t.harlan)


func _run(s: float) -> void:
	for i in int(s * 60.0):
		t.folk.happen.step(1.0 / 60.0, t.harlan)


## The one with the errand put by the one he's going to (tokens don't walk).
func _walked(who: StringName, to: StringName) -> void:
	t._token(who).position = t._token(to).position + Vector3(1.0, 0.0, 0.0)


func _said(prefix: String) -> Array:
	return (t.folk.heard as Array).filter(func(e: Array) -> bool: return String(e[1]).begins_with(prefix))


## Tonight's asking, foretold: the saloon girl means to have her four dollars at 20:25.
func _foretold(hp: TownHappenings) -> Dictionary:
	var x := {"kind": "dispute", "h": 20.4, "tries": 0, "book": "", "with": [String(GIRL), String(HAND)], "told": true}
	hp.due.append(x)
	return x


func _answers(hp: TownHappenings, ans: String) -> void:
	var at: Dictionary = (hp.d.word.mind as Dictionary).at
	at.backs_off = 99.0 if ans == "backs_off" else -99.0
	at.mouths_goes = -99.0
	at.mouths_stays = -99.0


func test_heard_is_a_line_by_its_key_or_its_beginning() -> void:
	_town()
	var ask := func(want: Variant) -> bool: return Speech.holds(&"heard", want, t.harlan)
	check(not ask.call("heard.eight_back.2") and not ask.call("heard.eight_back."), "nothing heard yet")
	_hear("heard.eight_back.2", &"barkeep")
	check(ask.call("heard.eight_back.2") and ask.call("heard.eight_back."), "heard, by its key and by its beginning")
	check(not ask.call("heard.eight_back.1") and not ask.call("heard.eight"), "not another line, nor half a key")
	_hear("civ.hurt", &"barkeep")
	check(not ask.call("civ.hurt"), "a groan isn't kept: only the talk a need can stand on")
	for id: String in t.folk.happen.replies.d.replies:
		var want: Variant = t.folk.happen.replies.d.replies[id].heard
		for k: String in (want if want is Array else [want]):
			check(Overheard.KEPT.any(func(b: String) -> bool: return k.begins_with(b)), "%s stands on talk that's kept (%s)" % [id, k])
	check(ask.call({"key": "heard.eight_back.2", "by": "barkeep", "today": true}), "said by the barkeep, today")
	check(not ask.call({"key": "heard.eight_back.2", "by": "saloon_girl"}), "not by her")
	check(not ask.call(["heard.eight_back.1", "heard.eight_back.2"]) and not ask.call([]) and not ask.call(""), "a list wants every one")
	# The next day, and through a save.
	var kept: Dictionary = JSON.parse_string(JSON.stringify(t.folk.overheard.save_dict()))
	t.folk.overheard.load_dict({})
	check(not ask.call("heard.eight_back.2"), "a fresh town hasn't heard it")
	t.folk.overheard.load_dict(kept)
	t.set_clock(9, 20.0)
	check(ask.call("heard.eight_back.2"), "still heard the next day, loaded")
	check(not ask.call({"key": "heard.eight_back.2", "today": true}), "but not today")
	t.folk.overheard.load_dict({"heard_day": {}})
	check(not ask.call("heard.eight_back."), "an older save has heard nothing")


## Every reply shut before its line, whatever else he's heard; open after; and only to its own man, faced.
func test_no_reply_shows_before_its_line_was_heard() -> void:
	var hp := _town()
	_foretold(hp)
	var lines := {"debt": [["happen.debt.means", GIRL]],
			"account": [["heard.hundred_eighteen.1", WRIGHT]],
			"eight": [["heard.eight_back.2", &"barkeep"]],
			"bread": [["heard.wiley_eating.1", GIRL], ["heard.wiley_eating.2", HIRAM]]}
	var whose := {"debt": HAND, "account": WRIGHT, "eight": GIRL, "bread": WILEY}
	check_eq((hp.replies.d.replies as Dictionary).keys(), lines.keys(), "the four")
	for id: String in lines:
		t.folk.overheard.load_dict({})
		for other: String in lines:
			if other != id:
				for l: Array in lines[other]:
					_hear(l[0], l[1])
		_face(whose[id])
		check_eq(_open(), [], "%s: shut, with every line but its own heard" % id)
		check(not hp.replies.say("reply." + id, t.harlan), "%s can't be said either" % id)
		for i in (lines[id] as Array).size():
			check_eq(_open(), [], "%s: shut till the last of its lines (%d)" % [id, i])
			_hear(lines[id][i][0], lines[id][i][1])
		check_eq(_open(), ["reply." + id], "%s: open once it's heard" % id)
		var text: String = hp.replies.text_of("reply." + id, t.harlan)
		check(text.length() > 10 and not text.contains("{"), "%s: his words, every slot filled (%s)" % [id, text])
		(t.harlan as Player).camera.look_at((t.harlan as Player).position + Vector3(0.0, 1.6, 5.0))
		check_eq(_open(), [], "%s: not with your back to them" % id)
		_face(whose[id], 6.0)
		check_eq(_open(), [], "%s: not across the room" % id)
	check(hp.replies.done.is_empty() and hp.replies.errands.is_empty(), "looking changed nothing")


func test_told_she_means_to_have_it_he_pays() -> void:
	var hp := _town()
	hp.step(0.1, t.harlan)
	_foretold(hp)
	_hear("happen.debt.means", GIRL)
	_answers(hp, "backs_off")
	_face(HAND)
	check_eq(hp.replies.text_of("reply.debt", t.harlan), "\"She means to have it by half past eight.\"", "what he heard, and when")
	var hers := hp.money.has(GIRL)
	var trust := float(t.folk.regard.opinions(GIRL).trust)
	check(hp.replies.say("reply.debt", t.harlan), "said")
	check(_said("reply.debt.goes").size() == 1 and t.folk.state[HAND] == &"called", "he says he'll go, and goes")
	check(hp.due.is_empty() and _open().is_empty(), "her asking's off, and the reply spent")
	_walked(HAND, GIRL)
	_run(3.0)
	check(hp.money.debt(HAND, GIRL) == 0 and hp.money.has(GIRL) == hers + 400 and hp.money.are_quits(HAND, GIRL), "the four dollars in her hand")
	check(_said("reply.debt.pays").size() == 1 and t.folk.state[HAND] == &"in", "said, and back to his day")
	check(float(t.folk.regard.opinions(GIRL).trust) > trust, "she trusts Harlan more for it")
	check(hp.history[-1].end == "paid" and hp.history[-1].by == "reply", "remembered: %s" % hp.history[-1])


func test_or_he_has_it_out_there_and_then() -> void:
	var hp := _town()
	hp.step(0.1, t.harlan)
	var x := _foretold(hp)
	_hear("happen.debt.means", GIRL)
	_answers(hp, "escalates")
	_face(HAND)
	check(hp.replies.say("reply.debt", t.harlan) and _said("reply.debt.hot").size() == 1, "he bristles")
	# A scene takes the town: he's let go, and her asking stands where it was.
	hp.stand_aside("scene")
	check(hp.due == [x] and t.folk.state[HAND] == &"in" and not hp.replies.going(), "stood aside, her asking still to come")
	check(hp.replies.say("reply.debt", t.harlan), "said again")
	_walked(HAND, GIRL)
	t.set_clock(8, 20.05)
	_run(3.0)
	check(hp.running.size() == 1 and hp.running[0].kind == "dispute" and hp.running[0].over == "debt", "the quarrel, twenty minutes before its hour: %s" % [hp.running])
	check(hp.due.is_empty() and hp.money.debt(HAND, GIRL) == 400, "not twice in a night, and still owed")


func test_a_word_of_last_weeks_debt_is_no_use() -> void:
	var hp := _town(20.0, 15)
	_foretold(hp)
	t.folk.overheard.load_dict({"lines": {"happen.debt.means": {String(GIRL): 8}}})
	_face(HAND)
	check_eq(_open(), [], "heard a week ago isn't tonight")
	_hear("happen.debt.means", &"smith")
	check_eq(_open(), [], "nor another man's debt")
	_hear("happen.debt.means", GIRL)
	check_eq(_open(), ["reply.debt"], "hers, tonight, is")
	t.set_clock(15, 20.45)
	check_eq(_open(), [], "and not once her hour's come")


func test_the_wagonwright_asks_him_with_the_room_listening() -> void:
	var hp := _town()
	_hear("heard.hundred_eighteen.1", WRIGHT)
	_face(WRIGHT)
	var at: Vector3 = t._token(BOSS).position
	t.folk.state[BOSS] = &"out"
	check_eq(_open(), [], "not of a man who isn't at his table")
	t.folk.state[BOSS] = &"in"
	var liking := float(t.folk.regard.opinions(WRIGHT).liking)
	check(hp.replies.say("reply.account", t.harlan), "said")
	check(_said("reply.account.goes").size() == 1 and t.folk.state[WRIGHT] == &"called", "he gets up")
	check(float(t.folk.regard.opinions(WRIGHT).liking) > liking, "and likes Harlan for it")
	_walked(WRIGHT, BOSS)
	_run(3.0)
	check(t._token(BOSS).position == at, "the shift boss sat where he was")
	check(hp.running.size() == 1 and hp.running[0].kind == "dispute" and hp.running[0].a == WRIGHT and hp.running[0].b == BOSS, "a dispute, the man owed opening: %s" % [hp.running])
	check(_said("reply.account.asks").size() == 1 and _said("happen.debt.").is_empty(), "in his own words for it")
	check(hp.trouble.options(t.harlan)[0] != "pay_up", "the mine's account isn't Garrow's own to pay")
	_run(6.0)
	check(not _said("happen.debt.owes.").is_empty(), "and Garrow answers")
	hp.stand_aside("hours")
	_face(WRIGHT)
	check_eq(_open(), [], "once a night")
	# Cold to Harlan, he keeps his own accounts.
	t.set_clock(15, 20.0)
	t.folk.regard.view_of[WRIGHT] = &"shot_a_man"
	t.folk.regard.shots_of[WRIGHT] = 3
	_face(WRIGHT)
	check(t.folk.regard.band(WRIGHT) in [&"cold", &"afraid"], "he's cold, or afraid")
	check(hp.replies.say("reply.account", t.harlan), "the next payday")
	check(_said("reply.account.no").size() == 1 and not hp.replies.going(), "and stays in his chair")


func test_the_saloon_woman_knows_you_know() -> void:
	var hp := _town(22.5)
	_hear("heard.eight_back.2", &"barkeep")
	_face(GIRL)
	var was: Dictionary = t.folk.regard.opinions(GIRL)
	check(hp.replies.say("reply.eight", t.harlan), "said")
	var now: Dictionary = t.folk.regard.opinions(GIRL)
	check(float(now.trust) < float(was.trust) and float(now.fear) > float(was.fear), "she trusts him less, and fears him some")
	check(t.folk.state[GIRL] == &"called" and _said("reply.eight.hers").size() == 1, "she says so, and moves off")
	_run(32.0)
	check(t.folk.state[GIRL] == &"in", "and comes back to her place")
	check_eq(_open(), [], "said once, it's said")
	# Kept: the use of it and what she holds.
	var folk: Dictionary = {"h": JSON.parse_string(JSON.stringify(hp.to_dict())), "r": t.folk.regard.save_dict()}
	hp.replies.done.clear()
	check_eq(_open(), ["reply.eight"], "(a town that never heard him say it)")
	hp.from_dict(folk.h)
	t.folk.regard.load_dict(folk.r)
	check(_open().is_empty() and float(t.folk.regard.opinions(GIRL).trust) < float(was.trust), "both kept in the save")


func _bread() -> TownHappenings:
	var hp := _town()
	StoryState.set_fact("nolaw.deputy", true)
	_hear("heard.wiley_eating.1", GIRL)
	_hear("heard.wiley_eating.2", HIRAM)
	_face(WILEY)
	check(hp.replies.say("reply.bread", t.harlan) and _said("reply.bread.owns").size() == 1, "he owns to it")
	check(hp.known_theft(WILEY).get("owner") == String(HIRAM), "a theft Harlan knows of: %s" % [hp.open])
	return hp


func test_wileys_bread_taken_for_it() -> void:
	var hp := _bread()
	check(hp.thief_in_front(t.harlan) == t._token(WILEY), "G would take him")
	var his := float(t.folk.regard.opinions(HIRAM).trust)
	check(hp.take(t._token(WILEY), t.harlan) and _said("reply.bread.caught").size() == 1 and _said("happen.theft.caught").is_empty(), "taken, in his own words")
	hp.on_law(&"jailed", WILEY)
	check(float(t.folk.regard.opinions(HIRAM).trust) < his, "Hiram, who left it out for him, holds it against the deputy")
	check(hp.history[-1].end == "jailed" and hp.history[-1].kind == "theft", "remembered")
	var c: Dictionary = TownScript.exchanges()["heard.wiley_eating"]["if"]
	check(not TownBarks.holds(c, {"hour": 20.0}), "and nobody says bread's going missing and he ain't looked into it")
	StoryState.set_fact("town.bread_jailed", false)
	check(TownBarks.holds(c, {"hour": 20.0}), "(it's that that stops it)")


## He'd two dollars of somebody's the same night (played): taken for the bread you'd just told him of, and jailed, it all
## goes back; none of it is left lie after.
func test_the_bread_and_two_dollars() -> void:
	var hp := _town()
	StoryState.set_fact("nolaw.deputy", true)
	hp.took(t._token(WILEY), t._token(&"miner"), "two dollars", t.harlan)
	hp.open[-1].known = true
	var cents := int(hp.open[-1].get("cents", 0))
	check(cents > 0, "he has the miner's money (%d c)" % cents)
	_hear("heard.wiley_eating.1", GIRL)
	_hear("heard.wiley_eating.2", HIRAM)
	hp.running.clear()
	_face(WILEY)
	check(hp.replies.say("reply.bread", t.harlan), "told of the bread")
	check(hp.take(t._token(WILEY), t.harlan) and _said("reply.bread.caught").size() == 1, "G takes him for the bread")
	var his := hp.money.has(&"miner")
	hp.on_law(&"jailed", WILEY)
	check(hp.money.has(&"miner") == his + cents, "the miner's money goes back too (%d c)" % cents)
	check(hp.open.all(func(o: Dictionary) -> bool: return o.answered == "jailed"), "nothing of his left open: %s" % [hp.open])
	var likes := float(t.folk.regard.opinions(WILEY).liking)
	hp._new_day(9)
	check(float(t.folk.regard.opinions(WILEY).liking) <= likes and not hp.history.any(func(e: Dictionary) -> bool: return e.end == "let_lie"), "and he wasn't let lie")
	check(hp.bold_thieves().is_empty(), "nor got away with it")


func test_wileys_bread_left_lie() -> void:
	var hp := _bread()
	var his := float(t.folk.regard.opinions(WILEY).liking)
	# Saved with it still open, and loaded: left lie.
	var kept: Dictionary = JSON.parse_string(JSON.stringify(hp.to_dict()))
	hp._new_day(9)
	check(float(t.folk.regard.opinions(WILEY).liking) > his, "the day turned: Wiley remembers it")
	check(hp.history[-1].end == "let_lie" and hp.bold_thieves().is_empty() and hp.open.is_empty(), "nobody was robbed, and he's no bolder: %s" % hp.history[-1])
	t.folk.regard.deeds.erase(WILEY)
	hp.from_dict(kept)
	check(float(t.folk.regard.opinions(WILEY).liking) > his and hp.history[-1].end == "let_lie", "through a save too")
	_face(WILEY)
	check_eq(_open(), [], "and it isn't said to him twice")


func test_let_go_for_the_bread_nobody_minds() -> void:
	var hp := _bread()
	var his := float(t.folk.regard.opinions(HIRAM).trust)
	check(hp.take(t._token(WILEY), t.harlan), "taken")
	hp.on_law(&"let_go", WILEY)
	check_eq(float(t.folk.regard.opinions(HIRAM).trust), his, "Hiram thinks no worse of him")
	check(hp.bold_thieves().is_empty() and hp.history[-1].end == "let_go", "and Wiley's no bolder")


## Trouble by is the word's; a gun out isn't talk; T says the reply through the quick word.
func test_t_is_the_reply_only_with_no_trouble_by() -> void:
	var hp := _town()
	_hear("heard.wiley_eating.1", GIRL)
	_hear("heard.wiley_eating.2", HIRAM)
	_face(WILEY)
	var w := QuickWord.new(t.harlan)
	w.trouble = hp.trouble
	check(w.in_reach(), "the pad's d-pad is the word's")
	hp.running.append({"kind": "dispute", "a": &"miner", "b": &"smith", "at": (t.harlan as Player).position, "escalated": "", "stayed": false})
	check_eq(_open(), [], "a quarrel by: T is for that")
	hp.running.clear()
	w.tap()
	check(w.said_line == "reply.bread" and hp.replies.done.has("bread"), "T says it (%s)" % w.said_line)
	w.tap()
	check_eq(w.said_line, "enough", "and then it's the plain word again")


## The words on the screen hold while they're up (played: the man moved as T went down, and "That's enough." was said).
func test_a_reply_on_the_screen_holds_under_your_thumb() -> void:
	var hp := _town()
	_hear("heard.wiley_eating.1", GIRL)
	_hear("heard.wiley_eating.2", HIRAM)
	var p := t.harlan as Player
	_face(WILEY)
	hp.replies._up = "reply.bread"
	hp.replies._up_s = 2.0
	p.camera.look_at(p.position + Vector3(5.0, 1.0, 5.0))
	check_eq(hp.replies.options(p, true), [], "looked away: no reply as it stands")
	check_eq(_open(), ["reply.bread"], "but its words are up, so it holds")
	var w := QuickWord.new(p)
	w.trouble = hp.trouble
	t.folk.state[WILEY] = &"called"
	w.tap()
	check(w.said_n == 0 and not hp.replies.done.has("bread"), "he can't answer this moment: nothing's said, not some other word (%s)" % w.said_line)
	t.folk.state[WILEY] = &"in"
	hp.replies._up_s = 0.0
	check_eq(_open(), [], "and once they're gone it's shut again")
