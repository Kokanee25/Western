extends TestCase
## Knowing vs true (#2078): Speech's `knows` need. A line is said only by a man who could know what it says:
## he saw it, heard it or was told it (TownNews.knows, built on #2082's knows_dead and BodyStages.knows), or his
## scene told him (Speech.tell, Act.claim_cast). SpeechWatch's `unknowing` catches one said without knowing.

var men: Array = []
var news: TownNews


func before_each() -> void:
	Speech.clear()
	StoryState.clear()
	news = TownNews.new()
	Speech.source(&"knows", func(fact: Variant, speaker: Node, _o: Dictionary) -> bool:
		return news.knows(StringName(Speech._id_of(speaker)), String(fact)))


func after_each() -> void:
	for m: Node in men:
		if is_instance_valid(m):
			m.queue_free()
	men.clear()
	Speech.clear()
	Speech.on = true
	StoryState.clear()
	news = null
	await physics_frames(2)


func _man(id: StringName) -> HumanBody:
	var him := HumanBody.new()
	him.body_model = &"outlaw"
	him.person_id = id
	add_child(him)
	men.append(him)
	return him


## A record of `whom` shot dead by `who`, and `pid`'s version of it (seen: who and whom; told: as given).
func _killing(whom: StringName, who: StringName) -> Dictionary:
	var r := news._new_record(&"killing", Vector3.ZERO)
	r.who = who
	r.whom = whom
	return r


func _holds(pid: StringName, r: Dictionary, who: StringName, dead := true) -> void:
	var v := news._version(pid, r, &"told")
	v.who = who
	v.whom = r.whom
	v.down = true
	v.dead = dead


func test_the_town_news_answers_what_a_man_knows() -> void:
	var r := _killing(&"townsman", TownNews.HARLAN)
	_holds(&"loudmouth", r, TownNews.HARLAN)
	_holds(&"barber", r, &"")  # (told it, the doer's slot lost)
	check(news.knows(&"loudmouth", "dead.townsman"), "one who holds him dead knows he's dead")
	check(not news.knows(&"storekeeper", "dead.townsman"), "one with no version doesn't")
	check(news.knows(&"loudmouth", "killer.townsman"), "and who did it, with the doer in his version")
	check(news.knows(&"barber", "dead.townsman") and not news.knows(&"barber", "killer.townsman"), "the barber knows he's dead, not who did it")
	check(news.knows(&"loudmouth", "news.%d" % r.id) and not news.knows(&"storekeeper", "news.%d" % r.id), "news.<rid>: he holds the record")
	check(news.knows(&"loudmouth", "harlan.shot") and news.knows(&"loudmouth", "harlan.killing"), "Harlan's deed, by what it was")
	check(not news.knows(&"barber", "harlan.shot"), "not by one who doesn't know Harlan did it")
	check(not news.knows(&"loudmouth", "fire"), "a fire isn't news: unknown, so false")
	check(not news.knows(&"loudmouth", "nothing.of.the.kind"), "an unknown fact is false")


func test_a_theft_known_with_or_without_who() -> void:
	var a := _man(&"thief")
	var b := _man(&"owner")
	await physics_frames(2)
	var r := news.happen(&"theft", a, b, Vector3.ZERO, "his watch", [], [])
	news.happen_to(&"owner", int(r.id), &"")
	news.happen_to(&"storekeeper", int(r.id), &"thief")
	check(news.knows(&"owner", "theft") and not news.knows(&"owner", "theft.who"), "the owner knows it went, not who")
	check(news.knows(&"storekeeper", "theft.who"), "the one who saw him knows who")
	check(not news.knows(&"barber", "theft"), "one who wasn't there doesn't")


func test_the_gate_says_a_line_only_if_he_knows() -> void:
	var a := _man(&"barber")
	await physics_frames(2)
	var r := _killing(&"townsman", &"cody")
	check(not Speech.say(a, "Poor Peck.", {"key": "dead.townsman.plain"}), "not said: he doesn't know Peck's dead")
	check_eq(String(Speech.refused[-1].why), "needs:knows", "refused for knowing (%s)" % [Speech.refused[-1]])
	_holds(&"barber", r, &"")
	check(Speech.say(a, "Poor Peck.", {"key": "dead.townsman.plain"}), "said once he's told (the key's `dead.{1}`)")
	check(not Speech.say(a, "Cody did it.", {"key": "talk.x", "needs": {"knows": ["dead.townsman", "killer.townsman"]}}),
			"a list: all of it, and he doesn't know who")
	check_eq(Speech.knows_of("dead.{1}", "dead.earl.fond"), ["dead.earl"], "the key's parts in a fact")
	# A scene tells its cast.
	Speech.settle()
	check(not Speech.say(a, "The camp.", {"key": "talk.y", "needs": {"knows": "scene.camp"}}), "not his scene")
	Speech.tell([a], ["scene.camp"])
	check(Speech.say(a, "The camp.", {"key": "talk.y", "needs": {"knows": "scene.camp"}}), "told by his scene: he knows it")
	Speech.tell(["loudmouth"], ["dead.earl"])  # (by id: a man not in the world yet)
	var b := _man(&"loudmouth")
	await physics_frames(2)
	check(Speech.knows(b, "dead.earl"), "told by id")
	# No town's news (a lab): nothing to know it by, so he does (BodyStages.knows' rule).
	Speech.clear()
	check(Speech.knows(a, "dead.townsman"), "no news: he knows")


func test_the_watch_catches_a_line_said_without_knowing() -> void:
	var a := _man(&"barber")
	await physics_frames(2)
	var w := SpeechWatch.new()
	Speech.on = false  # (main as it was: said all the same, and the watch judges it)
	Speech.say(a, "Poor Peck.", {"key": "dead.townsman.plain"})
	check_eq(int(w.n.get("unknowing", 0)), 1, "said without knowing: caught")
	check(w.faults().any(func(f: Array) -> bool: return f[0] == "unknowing"), "a fault a test and the soak fail on")
	check(w.report_md().contains("| heard: unknowing | 1 |"), "in the soak's section")
	Speech.on = true
	_holds(&"barber", _killing(&"townsman", &""), &"")
	Speech.settle()
	Speech.say(a, "Poor Peck.", {"key": "dead.townsman.plain"})
	check_eq(int(w.n.get("unknowing", 0)), 1, "known: no fault")
	w.stop()
	Speech.keep_log = false
