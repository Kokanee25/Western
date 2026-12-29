extends TestCase
## What the doctor makes of the deputy (#2231, TownBadge, config/badge.json), on the social lab's town (the game's own
## news, people and script on tokens; the doctor walking up and saying it is test_badge_valley.gd's):
## - he judges by the news he's heard: nothing he hasn't been told counts, nor what was done before the badge, nor a man
##   who had it coming as he has it, nor another man's doing;
## - drunk or cheating counts the second time, a man beaten when he'd quit the first;
## - one word for all he's heard; then a thing done after the word is the badge;
## - what he's heard keeps past the night and through a save; the badge gone, every line and need that asks for it stops.

const Run := preload("res://experiments/social_lab/lab_run.gd")
const DOC := &"doctor"

var t: RefCounted


func after_each() -> void:
	StoryState.clear()
	if t != null:
		t.close()
		t = null
	await physics_frames(2)


func _town() -> void:
	t = Run.make(7, self)
	t.set_clock(4, 14.0)
	t.place_all()
	StoryState.set_fact("nolaw.deputy", true, 3, 9.0)


func _b() -> TownBadge:
	return t.folk.badge


func _n() -> TownNews:
	return t.folk.news


## A record of Harlan's doing, with the doctor's version of it as told (`v` over it).
func _heard(v: Dictionary, day := 4, tell := true) -> Dictionary:
	var r := _n()._new_record(&"rough", Vector3.ZERO)
	r.day = day
	r.who = TownNews.HARLAN
	r.merge(v, true)
	if tell:
		var mine := _n()._version(DOC, r, &"told")
		mine.who = TownNews.HARLAN
		mine.merge(v, true)
	_b().listen()
	return r


func _beat(whom := &"miner", day := 4, tell := true) -> Dictionary:
	return _heard({"rough": true, "beaten": true, "whom": whom}, day, tell)


func test_he_judges_by_what_he_has_heard() -> void:
	_town()
	check(_b().due().is_empty(), "nothing heard, nothing to say")
	_beat(&"miner", 4, false)
	check(_b().due().is_empty(), "a beating he's not heard of")
	_beat(&"miner", 2)
	check(_b().due().is_empty(), "nor one before the badge was pinned on")
	_heard({"rough": true, "beaten": true, "whom": &"miner", "who": &"rancher"})
	check(_b().due().is_empty(), "nor one he has down to another man")
	_beat()
	check_eq(_b().due().get("charge", ""), "beaten", "one he's heard of")
	check_eq(_b().due().get("kind", ""), "word", "is a word first")
	StoryState.clear("nolaw.deputy")
	check(_b().due().is_empty(), "no badge, nothing to take")


func test_a_man_who_had_it_coming_is_no_charge_as_he_has_it() -> void:
	_town()
	_heard({"what": &"killing", "whom": &"miner", "first": &"miner", "dead": true, "down": true, "shots": 2})
	check(_b().due().is_empty(), "he drew first: cause")
	_heard({"what": &"killing", "whom": &"rancher", "first": TownNews.HARLAN, "dead": true, "down": true, "shots": 1})
	check_eq(_b().due().get("charge", ""), "killed", "Harlan fired first: none")
	_beat(&"earl")
	check_eq(_b().due().get("charge", ""), "killed", "the gravest is what he speaks of")


## #2292, played blind: the deputy shot two men dead in the saloon and it cost him nothing. The doctor had heard the shots
## from his own rooms, and a man who'd heard them was never told whose they were.
func test_shots_he_only_heard_he_is_told_whose() -> void:
	_town()
	var r := _heard({"what": &"killing", "whom": &"miner", "first": TownNews.HARLAN, "dead": true, "down": true, "shots": 3}, 4, false)
	var saw := _n()._version(&"barkeep", r, &"saw")
	saw.merge({"who": TownNews.HARLAN, "whom": &"miner", "first": TownNews.HARLAN, "dead": true, "down": true, "shots": 3}, true)
	_n()._version(DOC, r, &"heard").merge({"shots": 3}, true)
	_b().listen()
	check(_b().due().is_empty(), "bangs in the night, and nobody's name to them")
	check(_n()._piece(&"barkeep", DOC) == int(r.id), "the barkeep has it to tell him")
	_n().overnight()
	var v := _n().version_of(DOC, int(r.id))
	check(v.whom == &"miner" and v.how == &"told", "by morning he's been told (%s)" % [v])
	v.who = &""  # (one telling in three goes wrong: whoever told him couldn't say who)
	_b().listen()
	check_eq([_b().due().get("kind", ""), _b().due().get("charge", "")], ["take", "killed"], "he asks one who saw, and there's no word first")
	var ids: Array = _b()._words("take", "killed", int(r.id)).map(func(l: Array) -> String: return l[0])
	check_eq(ids, ["badge.heard.killed", "badge.take.now", "badge.taken"], "what he's heard, and the badge: not that he'd warned him")
	# What a man saw is still his own, whatever he's told.
	_n()._told(DOC, &"barkeep", int(r.id))
	check(_n().version_of(&"barkeep", int(r.id)).how == &"saw", "the barkeep saw it")


## Shot, and given his word for it, and the man dies of it after: that's a killing (#2292).
func test_a_man_who_dies_of_it_is_a_killing() -> void:
	_town()
	var r := _heard({"what": &"shooting", "whom": &"miner", "first": TownNews.HARLAN, "hit": true, "shots": 1})
	check_eq([_b().due().get("kind", ""), _b().due().get("charge", "")], ["word", "shot"], "shot: a word")
	StoryState.set_fact(TownBadge.WORD, _n().records.size(), 4, 14.0)
	check(_b().due().is_empty(), "he's had it")
	t.folk.state[&"miner"] = &"dead"
	_b().listen()
	check_eq([_b().due().get("kind", ""), _b().due().get("charge", "")], ["take", "killed"], "dead of it: the badge (%s)" % [_b().heard])


## A man doesn't bring up his own thieving, nor Sarge what Sarge said (#2292, played blind).
func test_nobody_tells_it_on_himself() -> void:
	_town()
	for k: Array in [[&"miner", {"happen": &"theft", "who": &"miner", "whom": &"liveryman", "over": "a watch"}], [TownDrunk.ID, {"bar": &"jibe", "who": TownNews.HARLAN}],
			[&"liveryman", {"bar": &"jailed_drunk", "who": TownNews.HARLAN, "whom": &"liveryman"}]]:
		var r := _n()._new_record(&"rough", Vector3.ZERO)
		r.merge(k[1], true)
		r["rough"] = true
		r.last_frame = -100000000
		for pid: StringName in [k[0], &"barkeep"]:
			_n()._version(pid, r, &"saw").merge((k[1] as Dictionary).merged({"rough": true}), true)
		check(_n().to_say(k[0]) == 0 and _n()._piece(k[0], &"rancher") == 0, "%s keeps it to himself" % k[0])
		check(_n().to_say(&"barkeep") == int(r.id), "the barkeep doesn't")
		_n().versions.clear()


## #2279: a man shot who stayed on his feet (`hit`, not `down`) is the `shot` charge; one who had shot somebody himself isn't.
func test_a_man_shot_on_his_feet_is_a_charge() -> void:
	_town()
	_heard({"what": &"shooting", "whom": &"miner", "first": TownNews.HARLAN, "hit": true, "shots": 1})
	check_eq([_b().due().get("kind", ""), _b().due().get("charge", "")], ["word", "shot"], "one shot and standing")
	t.close()
	StoryState.clear()
	_town()
	var r := _n()._new_record(&"shooting", Vector3.ZERO)
	_n()._version(DOC, r, &"told").merge({"who": &"miner", "whom": &"barkeep", "first": &"miner", "hit": true, "shots": 1}, true)
	_heard({"what": &"shooting", "whom": &"miner", "first": TownNews.HARLAN, "hit": true, "shots": 1})
	check(_b().due().is_empty(), "he'd shot the barkeep: cause")


func test_drink_and_cards_count_the_second_time() -> void:
	for k: Array in [[{"bar": &"drunk", "rough": true}, "drunk"], [{"cards": &"cheated"}, "cheated"]]:
		_town()
		_heard(k[0])
		check(_b().due().is_empty(), "%s once: he keeps it to himself" % k[1])
		_heard(k[0])
		check_eq(_b().due().get("charge", ""), k[1], "twice: a word")
		t.close()
		StoryState.clear()
	t = null


func test_let_go_only_when_there_was_a_shooting() -> void:
	_town()
	_heard({"law": &"let_go", "grave": false, "whom": &"miner", "rough": true})
	check(_b().due().is_empty(), "a drunk let go is his own business")
	_heard({"law": &"let_go", "grave": true, "whom": &"miner", "rough": true})
	check_eq(_b().due().get("charge", ""), "let_go", "a man who shot somebody isn't")


func test_after_the_word_only_what_is_done_after_it_takes_the_badge_and_it_keeps_through_a_save() -> void:
	_town()
	_beat(&"miner")
	_beat(&"rancher")
	StoryState.set_fact(TownBadge.WORD, _n().records.size(), 4, 14.0)  # (said)
	check(_b().due().is_empty(), "one word for all he'd heard")
	var late := _beat(&"earl", 4, false)
	_n()._version(&"earl", late, &"saw").merge({"rough": true, "beaten": true, "who": TownNews.HARLAN, "whom": &"earl"}, true)
	_n().overnight()  # the morning after: it's all over town
	check(not _n().version_of(DOC, int(late.id)).is_empty(), "a beating's round the town by morning, the doctor's too")
	check(_n().line_of(DOC, int(late.id), &"barkeep") != "", "and there are words for it")
	_b().listen()
	if _b().heard.has(str(late.id)):  # (one telling in three goes wrong: then it may be another man's doing)
		check_eq(_b().due().get("kind", ""), "take", "done after the word: the badge")
	_beat(&"storekeeper")
	check_eq(_b().due().get("kind", ""), "take", "done after the word: the badge")
	var snap: Dictionary = Run.snapshot(t)
	t.close()
	StoryState.clear()
	t = Run.make(7, self)
	t.set_clock(5, 9.0)
	check(_b().due().is_empty(), "a fresh town knows nothing of it")
	Run.restore(t, snap)
	check_eq(_b().due().get("kind", ""), "take", "loaded: he has it still")


func test_a_man_held_up_is_a_charge_as_he_has_it() -> void:
	_town()
	_heard({"law": &"robbed", "whom": &"earl"}, 4, false)
	check(_b().due().is_empty(), "nobody's told him")
	var r := _heard({"law": &"robbed", "whom": &"earl"})
	check_eq([_b().due().get("kind", ""), _b().due().get("charge", "")], ["word", "robbed"], "heard of, it's a word")
	check(_n().line_of(DOC, int(r.id), TownNews.HARLAN).begins_with("You held a gun on "), _n().line_of(DOC, int(r.id), TownNews.HARLAN))


func test_a_hold_up_is_all_over_town_and_the_man_names_you() -> void:
	_town()
	var man: HumanBody = t._token(&"miner")
	var b := _n().law(&"robbed", man, t.harlan, man.global_position, {"grave": true})
	_n().overnight()
	var v := _n().version_of(DOC, int(b.id))
	if not check(not v.is_empty(), "he has it by morning"):
		return
	v.who = &""  # (the name dropped in the telling)
	_b().listen()
	check_eq(_b().due().get("charge", ""), "robbed", "he asks the man himself: %s" % [v])


func test_every_charge_has_its_words() -> void:
	_town()
	var r := _beat()
	for c: String in _b().d.charges:
		for kind: String in ["word", "take"]:
			var w := _b()._words(kind, c, int(r.id))
			check_eq(w.size(), 2 if kind == "word" else 3, "%s for %s: %s" % [kind, c, w])
			for l: Array in w:
				check(not "{" in String(l[1]) and not "  " in String(l[1]), "filled in: %s" % l[1])


func test_the_same_man_twice_is_said_so() -> void:
	_town()
	_beat(&"miner")
	StoryState.set_fact(TownBadge.WORD, _n().records.size(), 4, 14.0)
	var again := _beat(&"miner")
	var other := _beat(&"earl")
	check_eq(_b()._words("take", "beaten", int(again.id))[0][0], "badge.again.same", "the man he spoke of before")
	check(String(_b()._words("take", "beaten", int(again.id))[0][1]).begins_with("The miner, again"), "by name: %s" % [_b()._words("take", "beaten", int(again.id))[0][1]])
	check_eq(_b()._words("take", "beaten", int(other.id))[0][0], "badge.again.beaten", "another man: now it's him")


func test_the_badge_gone_nobody_calls_you_deputy() -> void:
	StoryState.set_fact(TownBadge.TAKEN, 4)
	for l: Array in [["Deputy! There's a man shot.", "Mister! There's a man shot."], ["Morning, deputy.", "Morning, mister."],
			["Obliged, Deputy. Deputy, a word.", "Obliged, mister. Mister, a word."], ["Ask the deputy, he was there.", "Ask the new man, he was there."],
			["The deputy broke it up.", "The new man broke it up."], ["There's no deputy now.", "There's no deputy now."],
			["I'll do it without a deputy.", "I'll do it without a deputy."], ["Morning.", "Morning."]]:
		check_eq(Speech.unsworn(l[0]), l[1], l[0])
	# Every line in the town's script: nobody's spoken to as "Deputy" (a line that's of the badge itself needs it).
	var vocative := RegEx.create_from_string("(^|[.!?] |, )[Dd]eputy[,.!?]")
	for file: String in ["res://config/town_script.json", "res://config/civilian_lines.json", "res://config/valley_folk.json", "res://config/town_direction.json"]:
		var texts: Array = []
		_texts(JSON.parse_string(FileAccess.get_file_as_string(file)), texts)
		check(texts.size() > 5, file)
		for s: String in texts:
			check(vocative.search(Speech.unsworn(s)) == null, "%s: %s" % [file, Speech.unsworn(s)])


func _texts(v: Variant, out: Array) -> void:
	if v is Dictionary:
		for k: Variant in v:
			if not String(k).begins_with("_") and not k in ["trigger", "delivery", "reads", "setting", "title", "when", "note"]:
				_texts(v[k], out)
	elif v is Array:
		for x: Variant in v:
			_texts(x, out)
	elif v is String and " " in v:
		out.append(v)
