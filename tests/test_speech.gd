extends TestCase
## Speech (#2056, src/people/speech.gd): the one gate and the one director every line goes through.
## - nothing in src/ speaks round it (no other emit of Events.spoke / Events.overheard);
## - the gate: the dead, a man out cold and one not there say nothing; a line's `needs` (from its data) is
##   checked when it's said, an unknown need is false, and every need in the data is one the gate knows;
## - the director: scene > violence > the player's word > happenings > ambient; one thing at a time; a
##   scene's man says no happening's or ambient line; a line past its moment is dropped;
## - SpeechWatch catches a line that went round, and one by a man out cold.

const KNOWN := ["awake", "voice", "armed", "gun_out", "loaded", "wounded", "to", "player", "scene", "in_scene", "fact", "happening", "quiet", "crew_dead", "hit_by_own", "knows_down", "fighting", "knows", "barred", "planned", "pocket", "shots", "moment", "heard", "deputy", "quirk"]
## What a person's need (`to`, `player`) may ask of him.
const PERSON_KNOWN := ["alive", "awake", "within", "gun_out", "empty", "wounded", "person"]


## The brains' line files (#2089: their lists moved out of the code into data).
const BRAIN_LINES := ["res://config/outlaw_lines.json", "res://config/civilian_lines.json", "res://config/farm_lines.json"]


## A man's brain as Speech reads it: his rounds, when a friend's round last hit him.
class FakeBrain extends Node:
	var rounds := 5
	var hit_by_own_at := -INF


## Harlan as Speech sees him (#2070): his body's state in his wounds, his gun in his drink's `gun_out`.
class FakeHarlan extends Node3D:
	var wounds: Object
	var drink := FakeDrink.new()


class FakeWounds extends RefCounted:
	var physiology: Variant


class FakeDrink extends RefCounted:
	var out := false

	func gun_out() -> bool:
		return out

var said: Array = []
var men: Array = []


func before_each() -> void:
	Speech.clear()
	said.clear()
	Events.spoke.connect(_on_spoke)


func after_each() -> void:
	Events.spoke.disconnect(_on_spoke)
	for m: Node in men:
		if is_instance_valid(m):
			m.queue_free()
	men.clear()
	Speech.clear()
	StoryState.clear()
	await physics_frames(2)


func _on_spoke(who: Node, text: String) -> void:
	said.append([String(who.get("person_id")), text])


func _man(id: StringName, gun := true) -> HumanBody:
	var him := HumanBody.new()
	him.body_model = &"outlaw"
	him.person_id = id
	him.has_gun = gun
	add_child(him)
	men.append(him)
	return him


func _gd_files(dir: String, out: Array) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		_gd_files(dir.path_join(d), out)


func test_nothing_in_src_speaks_round_the_director() -> void:
	var files: Array = []
	_gd_files("res://src", files)
	check(files.size() > 300, "the source was read (%d files)" % files.size())
	for f: String in files:
		if f == "res://src/people/speech.gd":
			continue
		var n := 0
		for line: String in FileAccess.get_file_as_string(f).split("\n"):
			n += 1
			var code := line.get_slice("#", 0)
			check(not (code.contains("spoke.emit(") or code.contains("overheard.emit(") or code.contains("emit_signal(\"spoke\"")
					or code.contains("emit_signal(&\"spoke\"") or code.contains("emit_signal(\"overheard\"")),
					"%s:%d speaks through Speech.say, not the signal" % [f, n])


func test_every_need_in_the_data_is_one_the_gate_knows() -> void:
	var all: Dictionary = Speech.data().needs
	check(all.size() > 10, "config/speech.json has needs")
	var sets := all.values()
	for id: String in TownScript.lines():
		if not TownScript.says_needs(id).is_empty():
			sets.append(TownScript.says_needs(id))
	for f: String in DirAccess.get_files_at("res://config/moments"):
		if f.ends_with(".json"):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://config/moments/" + f))
			if d is Dictionary and (d as Dictionary).get("needs") is Dictionary:
				sets.append_array(((d as Dictionary).needs as Dictionary).values())
	for f: String in BRAIN_LINES:  # a brain's wordings with their own needs (#2089)
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(f))
		check(d is Dictionary, "%s reads" % f)
		for sec: String in d:
			if sec.begins_with("_") or not (d as Dictionary)[sec] is Dictionary:
				continue
			for kind: String in (d as Dictionary)[sec]:
				for w: Variant in (d as Dictionary)[sec][kind]:
					check(w is String or (w is Dictionary and (w as Dictionary).get("text") is String), "%s %s: a wording is text" % [f, kind])
					if w is Dictionary:
						sets.append((w as Dictionary).get("needs", {}))
	for needs: Variant in sets:
		if not needs is Dictionary:
			continue  # (a `_doc`)
		for k: String in needs:
			check(k in KNOWN, "a need the gate knows: %s" % k)
			if k in ["to", "player"] and needs[k] is Dictionary:
				for pk: String in needs[k]:
					check(pk in PERSON_KNOWN, "what %s may ask of him: %s" % [k, pk])
	check(Speech.needs_of("outlaw.call_hit").has("wounded"), "a key's own needs")
	check(Speech.needs_of("happen.pester.0").has("happening"), "the longest prefix's needs")
	check(Speech.needs_of("happen.word.some_new_answer").is_empty(), "a longer prefix over a shorter")
	check(Speech.needs_of("nothing.of.the.kind").is_empty(), "no entry: nothing needed")


func test_the_dead_the_out_cold_and_the_absent_say_nothing() -> void:
	var a := _man(&"speech_a")
	await physics_frames(2)
	check(Speech.say(a, "Evening."), "a living man speaks")
	check(said == [["speech_a", "Evening."]], "and it's heard")
	a.physiology.concussion = 30.0
	check(not a.physiology.is_conscious(), "(out cold)")
	check(not Speech.say(a, "Still here.", {"tier": Speech.Tier.SCENE}), "out cold: not even a scene's line")
	check(Speech.refused[-1].why == "out", "the reason kept: %s" % Speech.refused[-1].why)
	a.physiology.concussion = 0.0
	a.physiology.jaw_broken = true
	check(not Speech.say(a, "My jaw.", {"tier": Speech.Tier.SCENE}), "a broken jaw: no words")
	check(Speech.say(a, "Nnngh!", {"tier": Speech.Tier.SCENE, "key": "outlaw.grunt"}), "a grunt needs no voice (the data)")
	a.physiology.jaw_broken = false
	a.physiology.alive = false
	check(not Speech.say(a, "From beyond.", {"tier": Speech.Tier.SCENE}), "dead")
	check(Speech.refused[-1].why == "dead", "the reason kept")
	var b := HumanBody.new()
	b.person_id = &"speech_off_stage"
	check(not Speech.say(b, "Not here."), "a man not in the world")
	check(Speech.refused[-1].why == "absent", "the reason kept")
	b.free()
	check(said.size() == 2, "two lines came out in all (%d)" % said.size())


func test_a_lines_needs_are_checked_when_its_said() -> void:
	var a := _man(&"speech_a", false)
	var b := _man(&"speech_b")
	b.position = Vector3(3, 0, 0)
	await physics_frames(2)
	var v := Speech.Tier.VIOLENCE
	check(Speech.say(b, "Reloading! Cover me!", {"tier": v, "key": "outlaw.call_reloading"}), "a gun on him: the reloading call")
	check(not Speech.say(a, "Reloading! Cover me!", {"tier": v, "key": "outlaw.call_reloading"}), "no gun: no reloading call")
	check(Speech.refused[-1].why == "needs:armed", "the fact that failed: %s" % Speech.refused[-1].why)
	check(not Speech.say(a, "I'm hit! I'm hit!", {"tier": v, "key": "outlaw.call_hit"}), "unhurt: no 'I'm hit'")
	a.physiology.wounds = 1
	check(Speech.say(a, "I'm hit! I'm hit!", {"tier": v, "key": "outlaw.call_hit"}), "hurt: said")
	# The listener: there, awake, in earshot.
	check(Speech.say(a, "You hear me?", {"tier": v, "to": b, "needs": {"to": {"awake": true, "within": 5.0}}}), "to a man by him")
	b.position = Vector3(40, 0, 0)
	check(not Speech.say(a, "You hear me?", {"tier": v, "to": b, "needs": {"to": {"awake": true, "within": 5.0}}}), "not to one 40 m off")
	b.position = Vector3(3, 0, 0)
	b.physiology.concussion = 30.0
	check(not Speech.say(a, "You hear me?", {"tier": v, "to": b, "needs": {"to": {"awake": true}}}), "nor to one out cold")
	# The story's facts.
	check(not Speech.say(a, "Earl's dead.", {"tier": v, "needs": {"fact": {"nolaw.earl_dead": true}}}), "a fact not so")
	StoryState.set_fact("nolaw.earl_dead", true)
	check(Speech.say(a, "Earl's dead.", {"tier": v, "needs": {"fact": {"nolaw.earl_dead": true}}}), "the fact so: said")
	# A happening's line with no happening on; a need nobody answers.
	b.physiology.concussion = 0.0
	check(not Speech.say(a, "Evening, darlin'.", {"tier": v, "key": "happen.pester.0", "to": b}), "no happening: its line isn't said")
	Speech.source(&"happening", func(_w: Variant, _s: Node, _o: Dictionary) -> bool: return true)
	check(Speech.say(a, "Evening, darlin'.", {"tier": v, "key": "happen.pester.0", "to": b}), "one on: said")
	check(not Speech.say(a, "Hm.", {"tier": v, "needs": {"moon_is_cheese": true}}), "an unknown need is false")


func test_the_towns_happenings_need_their_listener_and_their_cause() -> void:
	# (#2070's first batch: the town script's own `needs` on happen.*, react.*, give_way.*.)
	check(Speech.needs_of("happen.pester.0").get("happening") == "pester", "a pester line needs a pester on")
	check(Speech.needs_of("happen.grudge.1").get("happening") == "dispute", "a dispute's line, a dispute")
	check(Speech.needs_of("happen.fight.0").has("to"), "a fight's line needs who it's at")
	check(Speech.needs_of("happen.word.backs_off").has("player"), "an answer to the deputy's word needs the deputy")
	check(Speech.needs_of("react.gun").has("to"), "'Put that up' needs the gun it's about")
	# (The second batch: the overheard exchanges, every turn to a man there, awake, in earshot.)
	check(Speech.needs_of("heard.light_tonight.2").has("to"), "an exchange's turn needs who it's said to")
	check(Speech.needs_of("heard.quiet_tonight.1").has("quiet") and Speech.needs_of("heard.quiet_tonight.1").has("to"), "'Quiet tonight' the quiet too")
	check(Speech.needs_of("heard.you.warm").has("player") and not Speech.needs_of("heard.you.warm").has("to"), "a turn to you, you")
	var a := _man(&"speech_a", false)
	var b := _man(&"speech_b")
	b.position = Vector3(2, 0, 0)
	await physics_frames(2)
	var h := Speech.Tier.HAPPENING
	Speech.source(&"happening", func(w: Variant, _s: Node, _o: Dictionary) -> bool: return w is bool or String(w) == "pester")
	check(Speech.say(a, "Evening, darlin'.", {"tier": h, "key": "happen.pester.0", "to": b}), "a pester on, she's by him: said")
	await physics_frames(int(Speech.seconds_of("Evening, darlin'.") * 60.0) + 10)
	check(not Speech.say(a, "You still owe me.", {"tier": h, "key": "happen.debt.0", "to": b}), "no dispute on: the debt's line isn't said")
	check(Speech.refused[-1].why == "needs:happening", "the reason kept: %s" % Speech.refused[-1].why)
	check(not Speech.say(a, "I said sit down.", {"tier": h, "key": "happen.pester.1"}), "nobody it's said to: not said")
	b.physiology.concussion = 30.0
	check(not Speech.say(a, "I said sit down.", {"tier": h, "key": "happen.pester.1", "to": b}), "said to a woman out cold: not said")
	check(Speech.refused[-1].why == "needs:to", "the reason kept: %s" % Speech.refused[-1].why)
	b.physiology.concussion = 0.0
	# A gun out: a man's drawn, holstered.
	var v := Speech.Tier.VIOLENCE
	b.gun_holstered = true
	check(not Speech.say(a, "Put that up or get out.", {"tier": v, "key": "react.gun", "to": b}), "his gun holstered: no 'put that up'")
	b.gun_holstered = false
	await physics_frames(2)
	check(b.gun_ready(), "(drawn)")
	check(Speech.say(a, "Put that up or get out.", {"tier": v, "key": "react.gun", "to": b}), "drawn: said")
	# Harlan: his body's in his wounds (#2070: `player: {alive}` was false for him), his gun in his drink.
	var c := _man(&"speech_c", false)
	var you := FakeHarlan.new()
	var fw := FakeWounds.new()
	fw.physiology = c.physiology
	you.wounds = fw
	add_child(you)
	men.append(you)
	you.add_to_group(&"player")
	you.position = Vector3(5, 0, 0)
	await physics_frames(int(Speech.seconds_of("Put that up or get out.") * 60.0) + 10)
	var w := Speech.Tier.PLAYER
	check(Speech.say(a, "All right. All right.", {"tier": w, "key": "happen.word.backs_off"}), "the deputy by: his word answered")
	Speech.settle()
	check(not Speech.say(a, "Easy with that iron.", {"tier": h, "key": "happen.cowed"}), "his gun put away: no 'easy with that iron'")
	check(Speech.refused[-1].why == "needs:player", "the reason kept: %s" % Speech.refused[-1].why)
	you.drink.out = true
	check(Speech.say(a, "Easy with that iron.", {"tier": h, "key": "happen.cowed"}), "drawn on him: said")
	c.physiology.alive = false
	Speech.settle()
	check(not Speech.say(a, "All right, deputy.", {"tier": w, "key": "happen.settled"}), "the deputy dead: nobody talks to him")
	you.position = Vector3(60, 0, 0)
	c.physiology.alive = true
	check(not Speech.say(a, "All right. All right.", {"tier": w, "key": "happen.word.backs_off"}), "nor 60 m off")


func test_the_bar_the_room_and_the_talk_need_who_theyre_at() -> void:
	# (#2075, batch 3: said a beat after they're picked, at a man nothing checks again.)
	check(Speech.needs_of("chat.reply.so").has("to"), "an answer to a neighbour needs him there and awake")
	check(Speech.needs_of("manners.tracked.later").has("to"), "a manners line needs whoever did it")
	check(Speech.needs_of("room.answer").has("to") and Speech.needs_of("room.heckle").has("to"), "the room's answers, their man")
	check(Speech.needs_of("bar.round.thanks").has("player") and Speech.needs_of("room.glass").has("player"), "thanks and the glass, you")
	check(Speech.needs_of("bar.serve.whiskey").is_empty(), "(the pour's word: said the frame it's checked, none)")
	check(Speech.needs_of("chat.cards").is_empty() and Speech.needs_of("chat.cards.earl").has("fact"), "only Earl's wording needs Earl")
	var a := _man(&"speech_a", false)
	var b := _man(&"speech_b")
	b.position = Vector3(2, 0, 0)
	await physics_frames(2)
	var w := Speech.Tier.PLAYER
	check(Speech.say(a, "Boots, friend. Boots.", {"tier": w, "key": "manners.tracked.warm", "to": b}), "to the man with muddy boots: said")
	b.physiology.alive = false
	Speech.settle()
	check(not Speech.say(a, "Mind the furniture.", {"tier": w, "key": "manners.chair_knocked", "to": b}), "to a dead man: not said")
	check(Speech.refused[-1].why == "needs:to", "the reason kept: %s" % Speech.refused[-1].why)
	b.physiology.alive = true
	b.physiology.concussion = 30.0
	check(not Speech.say(a, "That so.", {"key": "chat.reply.so", "to": b}), "an answer to a man out cold: not said")
	b.physiology.concussion = 0.0
	# Earl's tip: while he's alive (not set, alive, at Doc's), not once he's dead or at the undertaker's.
	Speech.settle()
	var t := "Earl tipped me a whole dollar last night. Then asked for it back."
	check(Speech.say(a, t, {"key": "chat.girl.earl"}), "Earl's tip, Earl alive: said")
	for dead: String in ["dead", "undertaker"]:
		StoryState.set_fact("nolaw.earl", dead)
		Speech.settle()
		check(not Speech.say(a, t, {"key": "chat.girl.earl"}), "Earl %s: not said" % dead)
	StoryState.set_fact("nolaw.earl", "doctor's")
	Speech.settle()
	check(Speech.say(a, t, {"key": "chat.girl.earl"}), "Earl at Doc's: said")


## The red of 12-19 (#2080): a talk bit looking at a man freed under it (taken in by the undertaker)
## must say its line to nobody, not raise a script error on the freed man.
func test_a_bit_at_a_man_freed_under_it_still_runs() -> void:
	var a := _man(&"speech_a", false)
	var brain := CivilianBrain.new()
	brain.name = "Brain"
	a.add_child(brain)
	var b := _man(&"speech_b")
	b.position = Vector3(2, 0, 0)
	await physics_frames(2)
	brain.start_bit({"what": &"nod", "for": 1.0, "look": b, "say": "That so.", "line": "room.answer", "say_at": 0.3})
	men.erase(b)
	b.free()
	for i in 3:
		brain._bit_step(0.2)  # (stepped as his chore steps it: past say_at, with the man gone)
	# (`say_tried`: he came to his line; `said` is whether Speech let it out, #2206)
	check(bool(brain.bit.get("say_tried", false)), "the bit ran on past its line")
	brain._bit_step(1.0)
	check(brain.bit.is_empty(), "and ended")


func _moment_needs(m: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://config/moments/%s.json" % m))
	return (d as Dictionary).get("needs", {}) as Dictionary


## Batch 4 (#2080): the moments' beats at a man need him; Kett's "they're dead, ain't they" his men dead.
func test_the_moments_need_who_theyre_at_and_kett_his_dead() -> void:
	var cab := _moment_needs("no_justice_cabin")
	check((cab.get("knife", {}) as Dictionary).has("to"), "Joe's 'Look at me' needs Kett")
	check((cab.get("not_only", {}) as Dictionary).has("crew_dead"), "Kett's 'they're dead' needs them dead")
	check((_moment_needs("sheriff_dies").get("gone", {}) as Dictionary).has("to"), "'He's gone, ma'am' needs her")
	check((_moment_needs("no_law_murder").get("gloat", {}) as Dictionary).has("to"), "Cody's word over Earl needs Earl")
	var joe := _man(&"speech_a", false)
	var kett := _man(&"speech_b", false)
	kett.position = Vector3(1.5, 0, 0)
	await physics_frames(2)
	var o := {"tier": Speech.Tier.SCENE, "key": "moment.no_justice_cabin.knife", "needs": cab.knife, "to": kett}
	check(Speech.say(joe, "Look at me. You were at my camp.", o), "to Kett alive: said")
	kett.physiology.alive = false
	Speech.settle()
	check(not Speech.say(joe, "Look at me. You were at my camp.", o), "to Kett dead: not said")
	check(Speech.refused[-1].why == "needs:to", "why: %s" % Speech.refused[-1].why)
	# His men: the cabin's source, from the hideout's tally when there's no hideout.
	var c := NoJusticeCabin.new()
	c.data = JSON.parse_string(FileAccess.get_file_as_string("res://config/moments/no_justice_cabin.json"))
	add_child(c)
	men.append(c)
	Speech.source(&"crew_dead", func(want: Variant, _s: Node, _o: Dictionary) -> bool: return c.crew_dead() == bool(want))
	var n := {"tier": Speech.Tier.SCENE, "key": "moment.no_justice_cabin.not_only", "needs": cab.not_only}
	StoryState.set_fact("nojustice.crew", {"dead": 4, "down": 1, "quit": 0, "fled": 1})
	check(c.line_beat(kett, "not_only") == "not_only_alive", "two of them left: the other words")
	Speech.settle()
	check(not Speech.say(joe, "Hell, they're dead, ain't they.", n), "two left: 'they're dead' not said")
	StoryState.set_fact("nojustice.crew", {"dead": 6, "down": 0, "quit": 0, "fled": 0})
	check(c.line_beat(kett, "not_only") == "not_only", "all six dead: his own words")
	Speech.settle()
	check(Speech.say(joe, "Hell, they're dead, ain't they.", n), "all dead: said")


## Batch 5 (#2089): the outlaws' lines are data; "He's empty!" needs the man empty, "Watch where you're
## shooting!" a friend's round in him.
func test_the_outlaws_lines_are_data_with_their_needs() -> void:
	check(OutlawBrain.LINES.size() >= 62, "his kinds from config/outlaw_lines.json (%d)" % OutlawBrain.LINES.size())
	check(OutlawBrain.LINES.keys().all(func(k: Variant) -> bool: return k is StringName), "keyed by StringName, as the code asks")
	check((OutlawBrain.LINES[&"jump"] as Array).has("Take him!"), "a kind's wordings")
	check((OutlawBrain.LINES[&"call_press"] as Array).all(func(w: Variant) -> bool: return w is String), "texts, whatever their needs")
	var a := _man(&"speech_a")
	var you := _man(&"speech_b")
	you.position = Vector3(4, 0, 0)
	await physics_frames(2)
	var press: Array = OutlawBrain.LINES[&"call_press"]
	var o := {"tier": Speech.Tier.VIOLENCE, "key": "outlaw.call_press", "to": you}
	var texts := func() -> Array: return Speech.true_wordings(a, o.key, press, o).map(func(w: Array) -> String: return w[0])
	check(you.held_gun != null, "(a gun in his hand)")
	var brain := FakeBrain.new()
	brain.name = "Brain"
	you.add_child(brain)
	check(not "He's empty! Get him!" in texts.call() and "Now! Rush him!" in texts.call(), "rounds in his gun: not 'He's empty!' (%s)" % [texts.call()])
	brain.rounds = 0
	check("He's empty! Get him!" in texts.call(), "his gun empty: 'He's empty!' (%s)" % [texts.call()])
	# A friend's round: in him, or past him.
	var mine := FakeBrain.new()
	mine.name = "Brain"
	a.add_child(mine)
	var w := {"tier": Speech.Tier.VIOLENCE, "key": "outlaw.watch_it"}
	check(not Speech.say(a, "Watch where you're shooting!", w), "nobody of his hit: not said")
	check(Speech.refused[-1].why == "needs:hit_by_own", "why: %s" % Speech.refused[-1].why)
	mine.hit_by_own_at = Speech.now()
	check(Speech.say(a, "Watch where you're shooting!", w), "a friend's round in him: said")
	Speech.settle()
	check(Speech.say(a, "Hey! Mind where you're aiming!", {"tier": Speech.Tier.VIOLENCE, "key": "outlaw.watch_it_near"}), "past him: the near miss's own line")


## Batch 5 (#2089): the townsfolk's, the farmhouse's and the runner's lines are data; "Put that thing away" needs
## your gun out, "Nobody's hurt" nobody down, Brody's "Quit your fidgeting, old man" the old man awake.
func test_the_towns_and_the_farms_lines_are_data_with_their_needs() -> void:
	check(CivilianBrain.LINES.size() >= 25 and HostageBrain.LINES.size() >= 11 and HouseDefence.CALLS.size() >= 10 \
			and FetchHelp.LINES.size() >= 5 and FarmhouseMission.IDLE.size() >= 7 and FarmhouseMission.FARM.size() >= 4, "the lists, from the data")
	check((CivilianBrain.LINES[&"relief_you"] as Array).all(func(w: Variant) -> bool: return w is String), "texts, whatever their needs")
	check(HouseDefence.CALLS.get(StringName("front"), []).size() == 2, "the defence's calls by place")
	var k := "civ.relief_you"
	check(Speech.wording_needs(k, "Put that thing away, mister. Please.").has("player"), "'Put that thing away' needs you")
	check(Speech.wording_needs(k, "Easy. Easy, now. Nobody's hurt.").has("knows_down"), "'Nobody's hurt' needs nobody down")
	check(Speech.wording_needs("farm.idle.brody", "Quit your fidgeting, old man.").has("to"), "Brody's word at the old man needs him")
	var brody := _man(&"speech_a")
	var old := _man(&"speech_b", false)
	await physics_frames(2)
	var o := {"to": old}
	var idle: Array = FarmhouseMission.IDLE[&"brody"]
	check(Speech.true_wordings(brody, "farm.idle.brody", idle, o).size() == 3, "the old man awake: all three")
	old.physiology.concussion = 30.0
	check(Speech.true_wordings(brody, "farm.idle.brody", idle, o).size() == 2, "out cold: not at him")


## Batch 5b (#2089): the lines already in data files, where the words claim what the caller doesn't check: Joe's
## leg and his "That was me" need a wound, "Not at me" your gun out, "You are hit" you hit; the card table's
## drifter's "...Earl." Earl the winner; the undertaker's words are at you.
func test_the_data_files_lines_need_what_their_words_claim() -> void:
	var joe := _man(&"speech_a", false)
	var you := _man(&"speech_b")
	you.position = Vector3(3, 0, 0)
	await physics_frames(2)
	var v := Speech.Tier.VIOLENCE
	for kind in ["your_shot", "down_leg", "leg_again", "cant_stand"]:
		joe.physiology.wounds = 0
		check(not Speech.say(joe, "x", {"tier": v, "key": "joe." + kind}) and Speech.refused[-1].why == "needs:wounded", "joe.%s unhurt: not said" % kind)
		joe.physiology.wounds = 1
		check(Speech.say(joe, "x", {"tier": v, "key": "joe." + kind}), "joe.%s hurt: said" % kind)
		Speech.settle()
	# "Harlan. Not at me." the gun in your hand; "You are hit" a wound on you.
	var harlan := FakeHarlan.new()
	harlan.add_to_group(&"player")
	var hw := FakeWounds.new()
	hw.physiology = _man(&"speech_c", false).physiology
	harlan.wounds = hw
	add_child(harlan)
	men.append(harlan)
	check(not Speech.say(joe, "Not at me.", {"tier": v, "key": "joe.not_me"}), "no gun in your hand: not 'Not at me'")
	harlan.drink.out = true
	check(Speech.say(joe, "Not at me.", {"tier": v, "key": "joe.not_me"}), "your gun out: said")
	Speech.settle()
	check(not Speech.say(joe, "You are hit.", {"tier": v, "key": "joe.you_hit"}), "no wound on you: not 'You are hit'")
	hw.physiology.wounds = 1
	check(Speech.say(joe, "You are hit.", {"tier": v, "key": "joe.you_hit"}), "a wound on you: said")
	Speech.settle()
	# The drifter's "...Earl.": about the man who won (the loser's `to`).
	var earl := _man(&"earl")
	var mike := _man(&"mike")
	await physics_frames(2)
	var game := CardGame.new()
	var lose: Array = game._lines(joe, "lose")  # (the common lines: texts)
	game.free()
	check(lose.all(func(l: Variant) -> bool: return l is String), "texts, whatever their needs")
	check(Speech.wording_needs("card.lose", "You're a lucky old man, Earl.").has("to"), "'...Earl' needs Earl the winner")
	var wording := ["You're a lucky old man, Earl."]
	check(Speech.true_wordings(joe, "card.lose", wording, {"to": earl}).size() == 1, "Earl won: said")
	check(Speech.true_wordings(joe, "card.lose", wording, {"to": mike}).is_empty(), "somebody else won: not Earl's")
	check(Speech.true_wordings(joe, "card.lose", wording, {}).is_empty(), "nobody named: not Earl's")
	# The undertaker's words are at you, in the room.
	you.position = Vector3(40, 0, 0)
	harlan.global_position = Vector3(40, 0, 0)
	check(not Speech.say(joe, "Stay, then.", {"tier": Speech.Tier.PLAYER, "key": "body.undertaker.stay"}), "you've gone: not said to nobody")
	harlan.global_position = Vector3(4, 0, 0)
	check(Speech.say(joe, "Stay, then.", {"tier": Speech.Tier.PLAYER, "key": "body.undertaker.stay"}), "you're there: said")


func test_the_directors_order() -> void:
	var a := _man(&"speech_a")
	await physics_frames(2)
	var long := "Well now, that is a long thing to be saying to a man on a night like this one."
	check(Speech.say(a, long, {"tier": Speech.Tier.PLAYER}), "an answer to you")
	check(Speech.speaking(a), "he's mid-line")
	check(not Speech.say(a, "Nice night."), "ambient talk waits for his answer")
	check(Speech.refused[-1].why == "busy", "the reason kept: %s" % Speech.refused[-1].why)
	check(not Speech.say(a, "You spilled it.", {"tier": Speech.Tier.HAPPENING}), "nor a happening's line")
	check(Speech.say(a, long, {"tier": Speech.Tier.HAPPENING}) == false and Speech.say(a, "Put that away.", {"tier": Speech.Tier.PLAYER}), "his answer to your next deed cuts his last")
	check(Speech.say(a, "Raise.", {"tier": Speech.Tier.HAPPENING, "key": "card.raise"}) == false, "(the table's talk waits too)")
	check(Speech.say(a, "Lord almighty!", {"tier": Speech.Tier.VIOLENCE}), "a shot: his cry cuts in")
	check(Speech.say(a, "I'm hit!", {"tier": Speech.Tier.VIOLENCE}), "and the next cry over it (the newest is what's happening)")
	check(Speech.say(a, "Harlan. Listen to me.", {"tier": Speech.Tier.SCENE}), "the scene's line over all")
	check(not Speech.say(a, "Lord!", {"tier": Speech.Tier.VIOLENCE}), "a reaction doesn't cut a scene's line")
	a.physiology.wounds = 1
	check(Speech.say(a, "Agh—!", {"tier": Speech.Tier.VIOLENCE, "key": "outlaw.hit"}), "but a cry of pain cuts anything (the data's `cuts`)")
	check(Speech.say(a, "Harlan. Listen to me.", {"tier": Speech.Tier.SCENE}), "(the scene's line again)")
	await physics_frames(int(Speech.seconds_of(long) * 60.0) + 60)
	check(not Speech.speaking(a), "done talking")
	check(Speech.say(a, "Lord!", {"tier": Speech.Tier.VIOLENCE}), "then the cry")


func test_a_scenes_cast_is_the_scenes() -> void:
	var a := _man(&"speech_a")
	var b := _man(&"speech_b")
	await physics_frames(2)
	check(Speech.say(a, "Sit.", {"tier": Speech.Tier.SCENE}), "a scene's line")
	await physics_frames(90)
	check(not Speech.speaking(a) and Speech.in_scene(a), "his line done, he's still the scene's")
	check(not Speech.say(a, "Hey! She said no.", {"tier": Speech.Tier.HAPPENING}), "no happening takes him (#2038)")
	check(Speech.refused[-1].why == "cast", "the reason kept: %s" % Speech.refused[-1].why)
	check(not Speech.say(a, "Nice night."), "nor ambient talk")
	check(Speech.say(a, "Call.", {"key": "card.call"}), "his table's talk goes on (cast_keeps)")
	check(Speech.say(a, "Raise you two.", {"key": "card.raise"}), "and the table's next line over its last (a system's own timing)")
	check(not Speech.say(a, "Whiskey.", {"key": "bar.order"}), "but not another system's line over it")
	await physics_frames(60)
	check(Speech.say(a, "Whiskey's a dollar.", {"tier": Speech.Tier.PLAYER}), "he still answers you")
	check(Speech.say(b, "Nice night."), "a man outside the scene talks as ever")
	# Claimed outright, until let go.
	Speech.claim([b])
	await physics_frames(120)
	check(not Speech.say(b, "Nice night."), "a claimed man says no ambient line")
	Speech.release([b])
	check(Speech.say(b, "Nice night."), "let go: he does")
	# The scene's hold wears off by itself.
	await physics_frames(int(float(Speech.data().scene_keeps_s) * 60.0) + 30)
	check(not Speech.in_scene(a), "the scene's hold on his voice ends")
	check(Speech.say(a, "Nice night."), "and he's the town's again")


func test_a_line_past_its_moment_is_dropped() -> void:
	var a := _man(&"speech_a")
	await physics_frames(2)
	var born := Speech.now()
	await physics_frames(60)
	check(Speech.say(a, "Mind yourself.", {"born": born, "keep_s": 2.0}), "a second late: still worth saying")
	await physics_frames(60 * 4)
	check(not Speech.say(a, "Mind yourself, I said.", {"born": born, "keep_s": 2.0}), "five seconds late: dropped")
	check(Speech.refused[-1].why == "late", "the reason kept: %s" % Speech.refused[-1].why)


func test_the_watch_catches_what_goes_wrong() -> void:
	var a := _man(&"speech_a")
	await physics_frames(2)
	var w := SpeechWatch.new()
	Speech.say(a, "Evening.", {"key": "pass.evening"})
	check(w.lines == 1 and w.faults().is_empty(), "a true line through Speech: no fault")
	Events.spoke.emit(a, "Round the back.")
	check(int(w.n.get("round", 0)) == 1, "a line straight to the signal went round the director")
	a.physiology.concussion = 30.0
	Events.spoke.emit(a, "Talking in my sleep.")
	check(int(w.n.get("out", 0)) == 1, "and one by a man out cold is caught")
	check(w.faults().size() == 3, "three faults a test fails on (%d)" % w.faults().size())
	a.physiology.concussion = 0.0
	# Off: what the gate would have stopped is said, and counted.
	Speech.on = false
	check(Speech.say(a, "I'm hit!", {"tier": Speech.Tier.VIOLENCE, "key": "outlaw.call_hit"}), "off: said though false")
	check(int(w.stopped().get("needs:wounded", 0)) == 1, "and counted: %s" % [w.stopped()])
	Speech.on = true
	check(int(w.by_key.get("pass.evening", 0)) == 1, "counted by key")
	check(w.report_md().contains("| heard: round | 2 |") or w.report_md().contains("| heard: round | 1 |"), "the soak's section")
	w.stop()
	Speech.keep_log = false


## "Somebody take that iron off him." of two men at their fists, no gun out and none fired (#2230): needs a shot heard
## lately.
func test_a_line_of_a_shooting_needs_a_shot() -> void:
	var a := _man(&"speech_a")
	await physics_frames(2)
	var iron := func() -> bool:
		return Speech.true_wordings(a, "civ.relief_saw", CivilianBrain.LINES[&"relief_saw"]).any(func(w: Array) -> bool:
			return String(w[0]).contains("iron") or String(w[0]).contains("firing"))
	var ago := [INF]
	Speech.source(&"shots", func(want: Variant, _s: Node, _o: Dictionary) -> bool: return float(ago[0]) <= float(want))
	check(not iron.call(), "no shot heard: nobody says he fired")
	ago[0] = 20.0
	check(iron.call(), "one heard: they do")
	Speech._sources.erase(&"shots")


## A fact's source is a method, never a lambda (#924): Speech's table of them is static, so at quit it's freed after
## the scripts, and a lambda whose script has gone writes into freed memory as it goes (the cabin's aborted the game
## at quit). Every `Speech.source(` in src/ is read; the lambdas in this file go with `clear`.
func test_no_source_in_the_game_is_a_lambda() -> void:
	var files: Array = []
	_gd_files("res://src", files)
	var found := 0
	for f: String in files:
		for line: String in FileAccess.get_file_as_string(f).split("\n"):
			if line.get_slice("#", 0).contains("Speech.source("):
				found += 1
				check(not line.contains("func("), "%s hands Speech.source a method, not a lambda" % f)
	check(found >= 3, "the sources are found (%d)" % found)
