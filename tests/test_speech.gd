extends TestCase
## Speech (#2056, src/people/speech.gd): the one gate and the one director every line goes through.
## - nothing in src/ speaks round it (no other emit of Events.spoke / Events.overheard);
## - the gate: the dead, a man out cold and one not there say nothing; a line's `needs` (from its data) is
##   checked when it's said, an unknown need is false, and every need in the data is one the gate knows;
## - the director: scene > violence > the player's word > happenings > ambient; one thing at a time; a
##   scene's man says no happening's or ambient line; a line past its moment is dropped;
## - SpeechWatch catches a line that went round, and one by a man out cold.

const KNOWN := ["awake", "voice", "armed", "gun_out", "loaded", "wounded", "to", "player", "scene", "in_scene", "fact", "happening", "quiet"]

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
	for needs: Variant in sets:
		if not needs is Dictionary:
			continue  # (a `_doc`)
		for k: String in needs:
			check(k in KNOWN, "a need the gate knows: %s" % k)
	check(Speech.needs_of("outlaw.call_hit").has("wounded"), "a key's own needs")
	check(Speech.needs_of("happen.pester.0").has("happening"), "the longest prefix's needs")
	check(Speech.needs_of("happen.word.backs_off").is_empty(), "a longer prefix over a shorter")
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
	check(not Speech.say(a, "Evening, darlin'.", {"tier": v, "key": "happen.pester.0"}), "no happening: its line isn't said")
	Speech.source(&"happening", func(_w: Variant, _s: Node, _o: Dictionary) -> bool: return true)
	check(Speech.say(a, "Evening, darlin'.", {"tier": v, "key": "happen.pester.0"}), "one on: said")
	check(not Speech.say(a, "Hm.", {"tier": v, "needs": {"moon_is_cheese": true}}), "an unknown need is false")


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
