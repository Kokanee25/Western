extends TestCase
## Harlan's notebook and watch (#1847; Notebook, config/notebook.json): each entry written once, the
## moment the story's facts say so, the newest on today's page and cued on screen till it can be read; the slice
## from a new game to the day after the funeral has an entry at every beat, each saying what's next;
## the watch tells the hour as a man reads it; the table names only facts the acts set; a load writes
## the past quietly and cues only the newest; in the valley, J opens it and its places are found.

var book: Notebook
var holder: Node


func before_each() -> void:
	StoryState.wipe()
	Notebook.forced = null
	book = Notebook.new()
	add_child(book)
	await physics_frames(1)


func after_each() -> void:
	StoryState.wipe()
	SaveGame.coming_in = false
	Notebook.now_hour = -1.0
	Notebook.forced = null
	Missions.forced = null
	if book != null and is_instance_valid(book):
		book.queue_free()
	book = null
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _top() -> String:
	var w := Notebook.written()
	return String(w[0].id) if not w.is_empty() else ""


# --- The table -------------------------------------------------------------------------------------

func test_every_fact_the_table_reads_is_one_an_act_sets() -> void:
	var sets := {}
	for a: Dictionary in Missions.acts():
		for f: String in a.get("sets", []):
			sets[f] = true
	for e: Dictionary in Notebook.data().entries:
		for k: String in (e.get("needs", {}) as Dictionary).keys() + (e.get("days_after", {}) as Dictionary).keys():
			var f := k.trim_prefix("!")
			if f.begins_with("cue."):
				check(Cues.data(f.trim_prefix("cue.")).size() > 0, "%s reads %s, a cue in cues.json" % [e.id, f])
				continue
			check(sets.has(f), "%s reads %s, which no act in missions.json sets" % [e.id, f])
		check(String(e.get("text", "")) != "", "%s has words" % e.id)


func test_every_where_names_a_place_a_man_would() -> void:
	for e: Dictionary in Notebook.data().entries:
		var w: Dictionary = e.get("where", {})
		if w.is_empty():
			continue
		check(String(w.get("point", "")) != "", "%s's townsman has a line" % e.id)
		check(not (String(w.point).contains(" m ") or String(w.point).contains("metre")), "no distances read off a map")


# --- The slice, beat by beat -----------------------------------------------------------------------

func test_the_slice_has_an_entry_at_every_beat_each_saying_what_next() -> void:
	# A new game: supply day at home (#1869), the list under it, once the morning's begun at its hour.
	check(not book.write(1, 12.0), "not before the opening's set its hour")
	StoryState.set_fact("sheriff.morning", true, 1, 10.0)
	check(book.write(1, 10.0), "book.write(1, 10.0)")
	check_eq(_top(), "home", "_top(), 'home'")
	check(book.cue_text().begins_with("Notebook: Town by noon"), "the first cue: %s" % book.cue_text())
	check(book.cue_text().contains("J: read it"), "the first cue says how to read the book")
	check((Notebook.data().entries[0].get("list", []) as Array).any(func(i: Variant) -> bool: return String(i.get("text", "") if i is Dictionary else i) == "Coffee"), "the shopping list")
	check(not book.write(1, 10.1), "nothing new: nothing written")
	# The shot as he sets out: the road.
	StoryState.set_fact("sheriff.shot", true, 1, 10.2)
	check(book.write(1, 10.2), "book.write(1, 10.2)")
	check_eq(_top(), "road", "_top(), 'road'")
	check(String(book.cued[-1]).begins_with("Notebook: Go and see."), "the shot's cue, after the list's: %s" % [book.cued])
	# The sheriff in at Doc's.
	StoryState.set_fact("sheriff.care", "good", 1, 11.9)
	check(not book.write(1, 11.9), "not while the doctor still needs a hand: the take-in's end card says when")
	StoryState.set_fact("cue.evening", true, 1, 12.0)
	check(book.write(1, 12.0), "book.write(1, 12.0)")
	check_eq(_top(), "sheriff_in", "_top(), 'sheriff_in'")
	check(String(Notebook.written()[0].next).contains("New Occidental"), "says where tonight is, by the sign's name")
	# Evening: the card game.
	check(not book.write(1, 15.0), "the afternoon is quiet")
	check(book.write(1, 19.6), "book.write(1, 19.6)")
	check_eq(_top(), "tonight", "_top(), 'tonight'")
	# The murder; Earl shot and carried; he dies.
	StoryState.set_fact("nolaw.murder", "earl", 1, 21.0)
	StoryState.set_fact("nolaw.carry", "on", 1, 21.0)
	StoryState.set_fact("nolaw.up", true, 1, 21.0)
	check(book.write(1, 21.0), "book.write(1, 21.0)")
	check_eq(_top(), "earl_shot", "_top(), 'earl_shot'")
	check(String(Notebook.written()[0].next).contains("Doc's"), "String(Notebook.written()[0].next).contains('Doc's')")
	StoryState.set_fact("nolaw.earl_died", "street", 1, 21.2)
	StoryState.set_fact("nolaw.murder", "done", 1, 21.3)
	StoryState.set_fact("nolaw.carry", "left_on_way", 1, 21.3)
	check(book.write(1, 21.3), "book.write(1, 21.3)")
	check_eq(_top(), "earl_dead", "_top(), 'earl_dead'")
	check(String(Notebook.written()[0].next).contains("Sleep"), "says to sleep")
	# Day 2: the morning, the summons, his death.
	StoryState.set_fact("nolaw.morning", true, 2, 6.0)
	check(book.write(2, 6.0), "book.write(2, 6.0)")
	check_eq(_top(), "morning", "_top(), 'morning'")
	StoryState.set_fact("nolaw.sheriff", "dying", 2, 7.5)
	check(book.write(2, 7.5), "book.write(2, 7.5)")
	check_eq(_top(), "summoned", "_top(), 'summoned'")
	StoryState.set_fact("nolaw.deputy", true, 2, 8.0)
	StoryState.set_fact("nolaw.sheriff", "dead", 2, 8.1)
	# (#2001: written when Doc says it, not 2.5 s before; the funeral's hour when he announces it, not 24 s before)
	check(not book.write(2, 8.1), "his body's died: nothing written till Doc says so")
	StoryState.set_fact("nolaw.gone_told", true, 2, 8.12)
	check(book.write(2, 8.12), "Doc's 'He's gone': written")
	check_eq(_top(), "sheriff_dead", "_top(), 'sheriff_dead'")
	check(not String(Notebook.written()[0].next).contains("ten o'clock"), "not the funeral's hour before Doc's said it")
	StoryState.set_fact("nolaw.funeral_told", true, 2, 8.2)
	check(book.write(2, 8.2), "Doc's announced the funeral: written")
	check_eq(_top(), "funeral_set", "_top(), 'funeral_set'")
	var next := String(Notebook.written()[0].next)
	check(next.contains("ten o'clock") and next.contains("church"), "the funeral's when and where: %s" % next)
	# Day 3: the funeral.
	StoryState.set_fact("nolaw.funeral_due", "today", 3, 5.0)
	check(book.write(3, 5.0), "book.write(3, 5.0)")
	check_eq(_top(), "funeral_today", "_top(), 'funeral_today'")
	StoryState.set_fact("nolaw.funeral", "attended", 3, 11.5)
	StoryState.set_fact("nolaw.offer_heard", true, 3, 11.5)
	check(book.write(3, 11.5), "book.write(3, 11.5)")
	check_eq(_top(), "buried", "the newest of two written at once is on top")
	check_eq(String(Notebook.written()[1].id), "baron_offer", "String(Notebook.written()[1].id), 'baron_offer'")
	# (#2016: the burial isn't Doc's word: on a reload Doc never reached the grave and the notebook sent
	# you to his office all the same.)
	check(not Notebook.next_of(Notebook.written()[0]).contains("Doc"), "buried, no word from Doc yet: %s" % Notebook.next_of(Notebook.written()[0]))
	check(not book.write(4, 9.0), "and no call to his office the next day without it")
	StoryState.set_fact("nolaw.doc_word", "funeral", 3, 11.6)
	check(Notebook.next_of(Notebook.written()[0]).contains("Doc wants me"), "Doc's word: his office tomorrow")
	# Day 4: No Justice's day.
	check(not book.write(3, 14.0), "the funeral's day is free")
	check(book.write(4, 9.0), "book.write(4, 9.0)")
	check_eq(_top(), "doc_word", "_top(), 'doc_word'")
	check_eq(Notebook.written().size(), 14, "every beat written once (#1869: supply day at home, then the road; #2001: Doc's death and funeral words apart)")


func test_left_on_the_road_and_earl_saved_have_their_own_words() -> void:
	StoryState.set_fact("sheriff.care", "left him", 1, 6.5)
	StoryState.set_fact("cue.evening", true, 1, 6.5)
	book.write(1, 6.5)
	check_eq(_top(), "sheriff_left", "_top(), 'sheriff_left'")
	StoryState.set_fact("nolaw.murder", "done", 1, 21.0)
	StoryState.set_fact("nolaw.earl", "doctor's", 1, 21.2)
	book.write(1, 21.2)
	check_eq(_top(), "earl_at_docs", "_top(), 'earl_at_docs'")
	check(not StoryState.has_fact("note.night_over"), "the plain night's entry is for an Earl not brought in")


func test_the_rescue_holds_till_earl_is_laid_at_doc_s_dead_or_left() -> void:
	# (#1944: at 21:52 the murder's end wrote "Nothing more to do tonight" with Earl still on your shoulder.)
	StoryState.set_fact("sheriff.care", "good", 1, 12.0)
	StoryState.set_fact("cue.evening", true, 1, 12.0)
	book.write(1, 19.6)
	check_eq(_top(), "tonight", "the evening's entry")
	StoryState.set_fact("nolaw.murder", "earl", 1, 21.5)
	StoryState.set_fact("nolaw.carry", "on", 1, 21.6)
	check(not book.write(1, 21.6), "nothing while the stranger keeps you sat (his hand on you, not yet the stand prompt)")
	StoryState.set_fact("nolaw.up", true, 1, 21.8)
	check(book.write(1, 21.8), "let up: get Earl to Doc's")
	check_eq(_top(), "earl_shot", "_top(), 'earl_shot'")
	# The murder's over and its facts set while you carry him (Earl still breathing, not at Doc's).
	StoryState.set_fact("nolaw.murder", "done", 1, 21.87)
	StoryState.set_fact("nolaw.earl", "alive", 1, 21.87)
	StoryState.set_fact("nolaw.carried_earl", "yes", 1, 21.9)
	check(not book.write(1, 22.65), "carrying him at 22:39: no 'nothing more to do tonight'")
	check_eq(_top(), "earl_shot", "still: get him up to Doc's")
	# Laid at Doc's: that's what's said.
	StoryState.set_fact("nolaw.earl", "doctor's", 1, 22.8)
	StoryState.set_fact("nolaw.carry", "laid", 1, 22.8)
	check(book.write(1, 22.8), "laid at Doc's")
	check_eq(_top(), "earl_at_docs", "_top(), 'earl_at_docs'")
	check(not StoryState.has_fact("note.night_over"), "never the plain night's")


## The night up to the carry, Earl shot and breathing on your shoulder (#1970's setup).
func _carrying_earl() -> void:
	StoryState.set_fact("sheriff.care", "good", 1, 12.0)
	StoryState.set_fact("cue.evening", true, 1, 12.0)
	book.write(1, 19.6)
	StoryState.set_fact("nolaw.murder", "done", 1, 21.9)
	StoryState.set_fact("nolaw.earl", "alive", 1, 21.9)
	StoryState.set_fact("nolaw.carry", "on", 1, 21.9)
	StoryState.set_fact("nolaw.up", true, 1, 21.9)
	check(book.write(1, 21.9), "up: get Earl to Doc's")
	check_eq(_top(), "earl_shot", "the rescue's entry")


## Nothing in the cue queue or the newest entry says sleep.
func _no_sleep(why: String) -> void:
	check(not String(Notebook.written()[0].next).contains("Sleep"), "%s: the newest entry doesn't say sleep: %s" % [why, Notebook.written()[0].next])
	for c: String in book.cued:
		check(not c.contains("Sleep"), "%s: no sleep cue: %s" % [why, c])


func test_earl_dead_at_doc_s_door_after_the_knock_waits_for_doc() -> void:
	# (#1970: the knock, Earl died on your shoulder, and "Nothing more to do tonight. Sleep" 19 s before
	# Doc said carry him in.)
	_carrying_earl()
	StoryState.set_fact("nolaw.knocked", true, 1, 22.75)
	check(not book.write(1, 22.75), "the knock alone: still the rescue")
	StoryState.set_fact("nolaw.earl_died", "door", 1, 22.77)
	check(book.write(1, 22.77), "dead at the door: told")
	check_eq(_top(), "earl_dead_door", "the door's entry")
	check(String(Notebook.written()[0].next).contains("Doc"), "wait for Doc: %s" % Notebook.written()[0].next)
	check(not String(book.cued[-1]).contains("breathing"), "never 'he's breathing' after he's dead")
	_no_sleep("Doc at the door")
	check(not book.write(1, 22.9), "Doc's first lines: nothing new")
	# (#2001: "Doc's coming to the door" stood after he'd answered: his word for the front room is written.)
	StoryState.set_fact("nolaw.lay_asked", true, 1, 22.95)
	check(book.write(1, 22.95), "Doc asks for the front room: written")
	check_eq(_top(), "lay_asked", "the front room's entry")
	check(String(Notebook.written()[0].next).contains("front room"), "carry him in: %s" % Notebook.written()[0].next)
	_no_sleep("Doc's asked for the front room")
	# Laid in the front room: then the night's over, once.
	StoryState.set_fact("nolaw.earl", "doctor's", 1, 23.0)
	StoryState.set_fact("nolaw.carry", "laid", 1, 23.0)
	check(book.write(1, 23.0), "laid: told")
	check_eq(_top(), "earl_laid_out", "laid out at Doc's")
	check(String(Notebook.written()[0].next).contains("Sleep"), "now sleep")
	check_eq(Array(book.cued).filter(func(c: String) -> bool: return c.contains("Sleep")).size(), 1, "one sleep cue")
	check(not StoryState.has_fact("note.earl_dead") and not StoryState.has_fact("note.night_over"), "not the plain ones as well")


func test_earl_dead_on_the_street_while_carried_says_go_on_or_leave_him() -> void:
	_carrying_earl()
	StoryState.set_fact("nolaw.earl_died", "street", 1, 22.5)
	check(book.write(1, 22.5), "dead on the way: told")
	check_eq(_top(), "earl_died_carrying", "dead before Doc's")
	_no_sleep("dead on the street, still held")
	# Carried on to the door and knocked: Doc's coming.
	StoryState.set_fact("nolaw.knocked", true, 1, 22.7)
	check(book.write(1, 22.7), "the knock")
	check_eq(_top(), "earl_dead_door", "wait for Doc")
	_no_sleep("knocked with him dead")


func test_earl_dead_and_let_go_on_the_way_ends_the_night() -> void:
	_carrying_earl()
	StoryState.set_fact("nolaw.earl_died", "street", 1, 22.5)
	book.write(1, 22.5)
	StoryState.set_fact("nolaw.carry", "left_on_way", 1, 22.6)
	check(book.write(1, 22.6), "left where he lies: the night's over")
	check_eq(_top(), "earl_dead", "the plain death")
	check(String(Notebook.written()[0].next).contains("Sleep"), "sleep")


func test_earl_dead_in_the_front_room_and_never_carried() -> void:
	_carrying_earl()
	StoryState.set_fact("nolaw.earl_died", "front_room", 1, 22.9)
	check(book.write(1, 22.9), "dead in the doorway, still held (no knock: E in the doorway)")
	_no_sleep("in the front room, still held")
	StoryState.set_fact("nolaw.earl", "doctor's", 1, 22.95)
	StoryState.set_fact("nolaw.carry", "laid", 1, 22.95)
	check(book.write(1, 22.95), "laid")
	check_eq(_top(), "earl_laid_out", "laid out")
	# Never carried: he dies on the saloon floor (the carry's `left`).
	StoryState.wipe()
	book.cued.clear()
	_carrying_earl()
	StoryState.set_fact("nolaw.earl_died", "yard", 1, 22.0)
	StoryState.set_fact("nolaw.carry", "left", 1, 22.0)
	check(book.write(1, 22.0), "left on the floor")
	check_eq(_top(), "earl_dead", "the plain death, sleep")


func test_the_evening_cue_doesn_t_say_he_s_there_before_he_is() -> void:
	# (#1970: at 19:30 "The man's waiting at the New Occidental" and he came at ~21:14.)
	StoryState.set_fact("sheriff.care", "good", 1, 12.0)
	StoryState.set_fact("cue.evening", true, 1, 12.0)
	StoryState.set_fact("day1.invited", true, 1, 13.0)
	StoryState.set_fact("run.goods", true, 1, 13.5)
	StoryState.set_fact("run.hinge", true, 1, 14.0)
	book.write(1, 14.0)
	check(book.write(1, 19.5), "19:30: the evening's entry")
	check_eq(_top(), "tonight", "tonight")
	check(not String(book.cued[-1]).contains("waiting"), "not 'waiting' before he's come: %s" % book.cued[-1])
	check(String(book.cued[-1]).contains("He'll find me"), "the invitation's word: %s" % book.cued[-1])
	# Never invited (missed the messenger): a plain reason to go, no invitation implied.
	StoryState.wipe()
	book.cued.clear()
	StoryState.set_fact("sheriff.care", "left him", 1, 12.0)
	StoryState.set_fact("cue.evening", true, 1, 12.0)
	book.write(1, 14.0)
	check(book.write(1, 19.6), "19:36")
	check(not String(book.cued[-1]).contains("He'll find") and not String(book.cued[-1]).contains("waiting"), book.cued[-1])
	check(String(book.cued[-1]).contains("New Occidental"), book.cued[-1])


func test_between_the_stand_and_the_carry_the_night_isn_t_over() -> void:
	# (#1944's replay: "Nothing more to do tonight" for 4 s after the stand prompt, before the barkeep's word.)
	StoryState.set_fact("nolaw.murder", "done", 1, 21.9)
	StoryState.set_fact("nolaw.earl", "alive", 1, 21.9)
	StoryState.set_fact("nolaw.carry", "due", 1, 21.9)
	StoryState.set_fact("nolaw.up", true, 1, 21.9)
	check(not book.write(1, 21.95), "shot and breathing, the carry to come: nothing yet")
	check(not StoryState.has_fact("note.night_over"), "no 'nothing more to do'")


func test_earl_left_or_never_carried_ends_the_night() -> void:
	StoryState.set_fact("nolaw.murder", "done", 1, 21.9)
	StoryState.set_fact("nolaw.earl", "alive", 1, 21.9)
	StoryState.set_fact("nolaw.carry", "on", 1, 21.9)
	check(not book.write(1, 22.0), "the carry on: not over")
	StoryState.set_fact("nolaw.carry", "no_earl", 1, 22.1)
	check(book.write(1, 22.1), "the carry gone: the night's over")
	check_eq(_top(), "night_over", "_top(), 'night_over'")


func test_the_invitation_keeps_the_meeting_and_points_at_what_s_left() -> void:
	# (#1944: invited at 13:20 with the goods got, the notebook sent you back to Hollis.)
	StoryState.set_fact("sheriff.care", "good", 1, 12.0)
	StoryState.set_fact("cue.evening", true, 1, 12.0)
	for k: String in ["run.coffee", "run.flour", "run.lamp_oil", "run.cartridges", "run.goods"]:
		StoryState.set_fact(k, true, 1, 12.8)
	StoryState.set_fact("run.hinge", true, 1, 13.0)
	book.write(1, 13.0)
	StoryState.set_fact("day1.invited", true, 1, 13.33)
	check(book.write(1, 13.33), "the invitation written")
	check_eq(_top(), "invited", "_top(), 'invited'")
	var next := String(Notebook.written()[0].next)
	check(not next.contains("Hollis's store"), "not back to the store: %s" % next)
	check(next.contains("barber"), "the bath's what's left: %s" % next)
	check(String(book.cued[-1]).contains("barber"), "and that's the cue: %s" % book.cued[-1])
	check(String(Notebook.written()[0].text).contains("New Occidental"), "the meeting kept in the book")
	StoryState.set_fact("run.bath", true, 1, 15.0)
	check(not Notebook.next_of(Notebook.data().entries.filter(func(e: Dictionary) -> bool: return e.id == "invited")[0], 15.0).contains("barber"), "bathed: not the barber's")
	var inv: Dictionary = Notebook.data().entries.filter(func(e: Dictionary) -> bool: return e.id == "invited")[0]
	check_eq(Notebook.next_of(inv, 20.5), "He'll find me at the New Occidental. Might as well sit in.", "at night")
	# Not yet to the store: the store, and its townsman's word.
	StoryState.facts.erase("run.goods")
	check(Notebook.next_of(inv, 13.5).contains("Hollis's store"), "goods not got: the store")
	check(Missions.holds(inv.where.get("needs", {})), "the way to Hollis's only while the goods aren't got")


func test_a_load_s_story_waits_for_its_clock() -> void:
	# (#1944: Continue cued Doc's with "Day 1, noon by the watch" beside the save's Day 2, 06:00.)
	holder = Node.new()
	add_child(holder)
	var clock := DayCycle.new()
	holder.add_child(clock)
	clock.day = 1
	clock.set_time(12.0)
	StoryState.set_fact("sheriff.morning", true, 1, 10.0)
	SaveGame.coming_in = true
	check(not book.step(), "a load coming in: nothing written against the clock not yet put back")
	check(book.covered(), "and a cue waits under it")
	SaveGame.coming_in = false
	clock.day = 2
	clock.set_time(6.0)
	check(book.step(), "the clock back: written")
	check(book._watch_line.text.begins_with("Sunday, the 25th of June"), "the watch reads the save's day: %s" % book._watch_line.text)


func test_a_missed_card_game_is_told_the_next_day() -> void:
	StoryState.set_fact("sheriff.care", "good", 1, 7.6)
	StoryState.set_fact("cue.evening", true, 1, 7.7)
	book.write(1, 7.7)
	book.write(1, 20.0)
	check_eq(_top(), "tonight", "the evening's reminder")
	check(not book.write(1, 23.0), "the same night: nothing new")
	check(book.write(2, 6.5), "the next morning: told it was missed")
	check_eq(_top(), "cards_again", "the missed game's entry on top, not day 1's evening")
	check(String(Notebook.written()[0].next).contains("again tonight"), "and that he's there again (#1874)")


func test_a_load_writes_the_past_quietly_and_cues_only_the_newest() -> void:
	StoryState.set_fact("sheriff.care", "good", 1, 7.6)
	StoryState.set_fact("cue.evening", true, 1, 7.7)
	StoryState.set_fact("nolaw.murder", "done", 1, 21.0)
	StoryState.set_fact("nolaw.earl_died", "door", 1, 21.1)
	StoryState.set_fact("nolaw.morning", true, 2, 6.0)
	book.write(2, 6.0)
	check_eq(book.cued.size(), 1, "one cue, not a pile: %s" % [book.cued])
	check(book.cued[0].contains("Doc will send"), book.cued[0])


# --- The cue on screen -----------------------------------------------------------------------------

func test_a_cue_stays_till_it_can_be_read_and_the_next_waits() -> void:
	book.cue("Notebook: one two three four five six seven eight nine ten.")
	book.cue("Notebook: the second.")
	var need := Cues.read_s("Notebook: one two three four five six seven eight nine ten.")
	check(need >= 3.0 + 0.33 * 11 - 0.01, "3 s and a reading's time: %.2f" % need)
	var t := 0.0
	while t < need - 0.2:
		book._cue_step(0.1)
		t += 0.1
	check(book.cue_text().contains("ten."), "still up at %.1f s" % t)
	book._cue_step(0.4)
	check_eq(book.cue_text(), "Notebook: the second.", "book.cue_text(), 'Notebook: the second.'")


## A night slept: a cue from before it isn't left up over the morning, with last night's hour (#1879).
func test_a_cue_from_before_a_sleep_is_gone_by_the_morning() -> void:
	book.cue("Notebook: go to bed.")
	check(book.cue_text() != "", "up")
	Events.hours_passed.emit(8.0, &"sleep")
	check_eq(book.cue_text(), "", "gone")
	book.cue("Notebook: the morning's.")
	check_eq(book.cue_text(), "Notebook: the morning's.", "the next one's shown")


func test_the_open_book_holds_the_banner_under_it() -> void:
	book.cue("Notebook: a line to read.")
	book.toggle()
	check_eq(book.cue_text(), "", "not drawn over the open book")
	for i in 100:
		book._cue_step(0.1)
	book.toggle()
	check_eq(book.cue_text(), "Notebook: a line to read.", "its time waited while the book was open")


# --- The watch -------------------------------------------------------------------------------------

func test_the_watch_reads_as_a_man_reads_it() -> void:
	check_eq(Notebook.watch_words(10.0), "ten o'clock in the morning", "Notebook.watch_words(10.0), 'ten o'clock in the morning'")
	check_eq(Notebook.watch_words(10.34), "twenty past ten in the morning", "Notebook.watch_words(10.34), 'twenty past ten in the morning'")
	check_eq(Notebook.watch_words(9.75), "a quarter to ten in the morning", "Notebook.watch_words(9.75), 'a quarter to ten in the morning'")
	check_eq(Notebook.watch_words(21.5), "half past nine at night", "Notebook.watch_words(21.5), 'half past nine at night'")
	check_eq(Notebook.watch_words(16.6), "twenty-five to five in the afternoon", "Notebook.watch_words(16.6), 'twenty-five to five in the afternoon'")
	check_eq(Notebook.watch_words(12.0), "noon", "Notebook.watch_words(12.0), 'noon'")
	check_eq(Notebook.watch_words(23.99), "midnight", "Notebook.watch_words(23.99), 'midnight'")


func test_the_book_opens_with_the_watch_and_the_newest_on_top() -> void:
	StoryState.set_fact("sheriff.shot", true, 1, 10.2)
	book.write(1, 10.2)
	StoryState.set_fact("sheriff.care", "good", 1, 12.0)
	StoryState.set_fact("cue.evening", true, 1, 12.0)
	book.write(1, 12.0)
	book.toggle()
	check(book.open and book.page.visible, "book.open and book.page.visible")
	var es: Array = book.page.entries
	check(String(es[-1].text).contains("Brought the sheriff in"), "today's page: %s" % es[-1].text)
	check(String(es[0].text).contains("A shot"), "the road on the page before: %s" % es[0].text)
	# Today's page: the day, the watch's words, and the newest's next boxed (rows of kind "next");
	# the road's next, gone by, on the page before: not struck, only what's done is (#1879).
	var rows := book.page.lay_out()
	var kinds := {}
	for r: Dictionary in rows:
		kinds["%d:%s" % [r.page, r.kind]] = true
	for k: String in ["1:day", "1:time", "1:text", "1:next", "0:when", "0:text", "0:past"]:
		check(kinds.has(k), "a %s row: %s" % [k, kinds.keys()])
	book.toggle()
	check(book.page.visible, "it's put away with a motion, not gone at once")
	book.page.settle()
	check(not book.page.visible, "J again puts it away")


func test_a_list_is_pencilled_and_crossed_off_as_it_s_done() -> void:
	book._data = {"entries": [{"id": "shop", "needs": {}, "text": "Out of most things.", "next": "To Hayes's store.",
			"list": ["Flour, 25 lb", {"text": "Coffee, 2 lb", "done": {"shop.coffee": true}}]}]}
	book.write(1, 9.0)
	StoryState.set_fact("shop.coffee", true, 1, 10.0)
	var es := book.page_entries()
	check_eq(es.size(), 1, "one entry")
	check_eq(es[0].list.size(), 2, "two items")
	check(not es[0].list[0].done and es[0].list[1].done, "the coffee bought, the flour not: %s" % [es[0].list])
	book.page.entries = es
	var kinds: Array = []
	for r: Dictionary in book.page.lay_out():
		kinds.append(String(r.kind))
	check(kinds.has("item") and kinds.has("done"), "pencilled and struck: %s" % [kinds])


func test_everything_fits_the_page_at_the_steam_deck_s_size_and_1080p() -> void:
	# Lay the whole slice's entries out: every row is on a ruled line of its page.
	for e: Dictionary in Notebook.data().entries:
		StoryState.set_fact(Notebook.FACT + String(e.id), true, 1, 8.0)
	book.page.entries = book.page_entries()
	var rows_per_page := int((1000.0 - NotebookPage.HEAD - 40.0) / NotebookPage.RULE) - 1
	var width := NotebookPage.PAGE_ASPECT * 1000.0 - 2.0 * NotebookPage.MARGIN
	for r: Dictionary in book.page.lay_out():
		check(int(r.row) < rows_per_page, "row %d on the page: %s" % [r.row, r.text])
		if String(r.kind) != "time":
			var w := NotebookPage.HAND.get_string_size(String(r.text), HORIZONTAL_ALIGNMENT_LEFT, -1, int(r.size)).x
			check(w + float(r.get("indent", 0.0)) <= width + 1.0, "within the margins: %s (%.0f)" % [r.text, w])


# --- Off where the story doesn't run ---------------------------------------------------------------

func test_off_without_the_valley_s_folk() -> void:
	check(not Notebook.active(get_tree(), PackedStringArray(["--notebook"])), "no valley folk: no story")
	Notebook.forced = true
	check(Notebook.active(get_tree()), "Notebook.active(get_tree())")


# --- In the valley ---------------------------------------------------------------------------------

func test_in_the_valley_a_new_game_writes_the_road_and_its_places_are_found() -> void:
	Notebook.forced = true
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	var valley: Node = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	check(p.notebook != null, "the player has a notebook")
	StoryState.set_fact("sheriff.morning", true)  # (the opening's first fact, as its act sets it at its hour: #1869)
	var waited := 0
	while not StoryState.has_fact("note.home") and waited < 60:
		await physics_frames(5)
		waited += 5
	check(StoryState.has_fact("note.home"), "supply day written in play (#1869: the road's after the shot)")
	check(p.notebook.cue_text().begins_with("Notebook:"), "and cued: %s" % p.notebook.cue_text())
	for place: String in ["saloon", "doctor", "cemetery"]:
		check(p.notebook.place_at(place) != Vector3.INF, "%s found" % place)
	Input.action_press(&"notebook")
	await physics_frames(2)
	Input.action_release(&"notebook")
	await physics_frames(2)
	check(p.notebook.open, "J opens it")
	check_eq(p.notebook.page.day, 1, "the page's day")
	p.notebook.toggle()


func test_the_page_sound_is_a_short_rustle_not_silence() -> void:
	for id: StringName in [&"page_open", &"page_close"]:
		check(id in SynthSounds.ALL, "%s made ahead with the rest" % id)
		var w := SynthSounds.get_sound(id)
		var secs := w.get_length()
		check(secs > 0.2 and secs < 0.6, "%s lasts %.2f s" % [id, secs])
		var loud := 0
		var d := w.data
		for i in range(0, d.size() - 1, 64):
			if absi(d.decode_s16(i)) > 2000:
				loud += 1
		check(loud > 20, "%s is heard (%d loud samples)" % [id, loud])


func test_the_time_is_pencilled_as_off_his_watch() -> void:
	check_eq(NotebookPage.pencil_time(10.25), "¼ past 10 a.m.", "quarter past")
	check_eq(NotebookPage.pencil_time(15.5), "½ past 3 p.m.", "half past, afternoon")
	check_eq(NotebookPage.pencil_time(18.67), "20 to 7 p.m.", "twenty to")
	check_eq(NotebookPage.pencil_time(11.75), "¼ to 12 p.m.", "a quarter to noon")
	check_eq(NotebookPage.pencil_time(12.0), "noon", "noon")
	check_eq(NotebookPage.pencil_time(23.99), "midnight", "midnight")
	check_eq(NotebookPage.pencil_time(7.0), "7 a.m.", "on the hour")
	check_eq(NotebookPage.pencil_time(0.5), "½ past 12 a.m.", "half past midnight")


func test_a_long_entry_carries_over_and_its_list_stays_whole() -> void:
	var long_next := " ".join(PackedStringArray(["Doc says come back tonight, and the rest of it."]).duplicate()).repeat(4)
	book.page.entries = [{"day": 1, "part": "morning", "text": "Brought the sheriff in.", "next": long_next,
			"list": [{"text": "Flour", "done": true}, {"text": "Coffee", "done": false}, {"text": "Oil", "done": false}]}]
	var rows := book.page.lay_out()
	var pages := {}
	var day_at := []
	var time_at := []
	for r: Dictionary in rows:
		if String(r.kind) in ["item", "done"]:
			pages[int(r.page)] = true
		if String(r.kind) == "day":
			day_at = [r.page, r.row]
		if String(r.kind) == "time":
			time_at = [r.page, r.row]
	check_eq(pages.size(), 1, "the list on one page: %s" % [pages.keys()])
	check_eq(time_at, day_at, "the time on the day's line")


func test_his_hand_writes_the_same_line_the_same_each_time() -> void:
	var a := book.page.hand(null, "Brought the sheriff in", Vector2.ZERO, 30, Color.BLACK, 42)
	var b := book.page.hand(null, "Brought the sheriff in", Vector2.ZERO, 30, Color.BLACK, 42)
	check_eq(a, b, "same seed, same width")
	var plain := NotebookPage.HAND.get_string_size("Brought the sheriff in", HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	check(absf(a - plain) < plain * 0.06, "rough but the font's width: %.0f vs %.0f" % [a, plain])
