extends TestCase
## Regard and the barks (townsfolk step 9, #1152; docs/briefs/townsfolk.md §5, §8's barks row):
## - every line the picker may say has an `if` it understands, a speaker some townsman's pools hold;
## - the most specific line that fits wins; news he doesn't hold is never his to say;
## - once a day a person, nobody says a line another said within the minute, one bark a group;
## - a 10-minute walk past the town: no id twice from one person, none without its news;
## - regard: each man's band from his own view of Harlan and the story's facts, the town's the average;
## - what you see by band (a man in a plain world): a nod, a look away, a turned shoulder, a step aside.

const ONS := ["pass", "chat", "chat.reply", "knock", "knock.wait", "react.shot_far", "react.flee", "react.ring", "react.doc", "react.gun", "react.back", "react.back.saw", "react.back.you", "react.shove", "react.arrest", "react.jailed", "react.let_go", "undertaker", "room.toast", "room.hail", "room.leave", "room.answer", "room.glass", "room.heckle", "room.not_funny", "bar.round.thanks", "bar.alone", "bar.deputy", "bar.drunk", "jibe.first", "jibe", "jibe.nod", "jibe.shake", "jibe.shove", "jibe.drink", "jibe.drink.again", "jibe.lead", "jibe.let_go", "jibe.jail", "jibe.heard", "tank.lead", "tank.let_go", "tank.jail", "react.jailed_drunk", "react.looked_away", "react.looked_away.theft", "react.steady.shot", "react.steady.fire", "react.steady.blast", "react.steady.hat", "react.steady.down", "react.steady.brawl", "heard", "heard.you",
	# The small happenings (#993): each line is its own moment, said by TownHappenings.
	"happen.debt.0", "happen.debt.1", "happen.debt.2", "happen.grudge.0", "happen.grudge.1", "happen.grudge.2", "happen.spill.0", "happen.spill.1", "happen.spill.2", "happen.walk", "happen.shove", "happen.settled", "happen.cowed", "happen.theft.cry.mine", "happen.theft.cry", "happen.theft.missed", "happen.theft.tell.mine", "happen.theft.tell", "happen.theft.tell.nobody.mine", "happen.theft.tell.nobody", "happen.theft.caught", "happen.theft.let_go",
	# Pestering, the fist fight and the quick word's answers (#2038), TownTrouble's.
	"happen.pester.0", "happen.pester.1", "happen.pester.2", "happen.pester.her.0", "happen.pester.her.1", "happen.pester.her.2", "happen.pester.her.moves", "happen.pester.her.off", "happen.pester.her.thanks", "happen.pester.barkeep", "happen.pester.room", "happen.pester.off", "happen.pester.shove", "happen.fight.0", "happen.fight.1", "happen.fight.crowd", "happen.fight.down", "happen.word.backs_off", "happen.word.mouths_goes", "happen.word.mouths_stays", "happen.word.escalates.shove", "happen.word.escalates.swing", "happen.word.escalates.gun",
	# Asked (#2206): a woman pestered asks the deputy; a man who won't go (`stay`).
	"happen.pester.her.ask", "happen.stay.0", "happen.stay.1", "happen.stay.man", "happen.stay.man.goes", "happen.stay.ask",
	"happen.stay.agreed", "happen.stay.refused", "happen.stay.out", "happen.stay.thanks",
	# The saloon's last hour (#2238): TownLastHour's, and the shut bar's (BarService).
	"happen.cut.offer", "happen.cut.take", "happen.cut.card", "happen.cut.square", "happen.cut.double",
	"happen.last.call", "happen.last.answer", "happen.last.time", "happen.last.you", "bar.shut",
	# Pushing by (#1939, PlayerGiveWay): the man nudged aside grumbles; again and again, it's rude.
	"give_way.nudge", "give_way.rude",
	# Put on the floor by fists (#2231): the room's word as he comes in the next day.
	"room.beaten",
	# Main Street's quirks (#2154), TownQuirks' and PaydayRails'.
	"quirk.barrel", "quirk.barrel.which", "quirk.rail", "quirk.rail.gone", "quirk.bench", "quirk.bench.sit",
	"quirk.bench.tip", "quirk.coffin", "quirk.dock", "quirk.dock.sweep"]
const KNOWN := ["on", "once", "regard", "view", "fact", "day", "hour", "spot", "at", "whom", "who_you", "shaken", "indoors", "opinion", "you", "sober", "law", "laid_out", "laid_you_out", "saw", "not_who"]
const FACTS := ["news.", "nolaw.", "sheriff.", "nojustice.", "kett.", "day1.", "badge.", "town."]

var world: Node3D


func before_each() -> void:
	StoryState.clear()


func after_each() -> void:
	StoryState.clear()
	if world != null and is_instance_valid(world):
		world.queue_free()
		world = null
		await physics_frames(2)


func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(ValleyFolk.DATA))


func _ctx(pid: String, more := {}) -> Dictionary:
	var c := {"pid": pid, "pools": ["townsman"], "band": "wary", "view": "", "hour": 13.0, "day_kind": "ordinary",
			"spot": "stand", "at": [], "shaken": false, "indoors": false, "opinion": {}}
	c.merge(more, true)
	return c


func test_every_picked_line_has_an_if_the_picker_knows() -> void:
	var pools := {}
	for id: String in (_data().barks.pools as Dictionary):
		for p: String in _data().barks.pools[id]:
			pools[p] = true
	var n := 0
	for id: String in TownScript.meta():
		var c: Dictionary = TownScript.meta()[id]["if"]
		if c.is_empty():
			continue
		n += 1
		check(String(c.get("on", "")) in ONS or (String(c.get("on", "")).begins_with("silence.") and (_data().silences.kinds as Dictionary).has(String(c.on).trim_prefix("silence."))), "%s: a moment that asks for it (%s)" % [id, c.get("on")])
		for k: String in c:
			check(k in KNOWN, "%s: a condition the picker knows (%s)" % [id, k])
		for f: String in (c.get("fact", {}) as Dictionary):
			var any := false
			for pre: String in FACTS:
				any = any or f.trim_prefix("!").begins_with(pre)
			check(any, "%s: a story fact (%s)" % [id, f])
		check(pools.has(String(TownScript.meta()[id].speaker)), "%s: somebody's pool speaks it (%s)" % [id, TownScript.meta()[id].speaker])
		check(not TownScript.words(id).is_empty(), "%s has words" % id)
	check(n >= 40, "the barks are wired (%d lines with an if)" % n)


func test_the_most_specific_line_wins() -> void:
	StoryState.set_fact("nolaw.deputy", true)
	# A warm man before ten who holds that Harlan stopped a killer: his news first, then the badge's
	# warm word, then the morning's.
	var c := _ctx("a", {"band": "warm", "hour": 8.0, "view": "stopped_a_killer"})
	var ids := TownBarks.fitting("pass", c)
	check(ids.size() >= 3 and ids[0] == "harlan.killer.nod", "his news first (%s)" % [ids])
	check(ids.find("deputy.first") >= 0 and ids.find("deputy.first") < ids.find("day.morning"), "the badge first seen before plain morning (%s)" % [ids])
	check(not TownBarks.fitting("pass", _ctx("doctor", {"band": "warm", "hour": 8.0})).has("deputy.first"), "not the doctor's: he pinned it on")
	var wf := TownBarks.fitting("pass", _ctx("w", {"pools": ["townswoman"], "band": "warm"}))
	check(not wf.is_empty() and wf[0] == "deputy.for", "a warm woman: glad somebody's wearing it (%s)" % [wf])
	# A woman's pool first: her own line over the shared one.
	var w := _ctx("w", {"pools": ["townswoman"], "view": "shot_a_man"})
	check(TownBarks.fitting("pass", w)[0] == "harlan.shot.woman", "the woman's own (%s)" % [TownBarks.fitting("pass", w)])


## The nine who come in on a payday (#2206): each turns to you with words of his own, his name the
## first time, the badge once, and never on another night or out of the saloon.
func test_the_payday_men_turn_to_you_with_their_own() -> void:
	var pools: Dictionary = _data().barks.pools
	for pid: String in ["shift_boss", "hardware", "wagonwright", "swede", "night_miner", "section_hand", "gallegos_son", "joiner", "bank_clerk"]:
		check((pools.get(pid, []) as Array).has(pid), "%s has a pool of his own" % pid)
		var c := _ctx(pid, {"pools": pools.get(pid, []), "hour": 21.0, "day_kind": "payday", "spot": "drink", "at": ["saloon"], "indoors": true})
		var plain := TownBarks.fitting("heard.you", c)
		check(not plain.is_empty() and plain[0] == "heard.you.%s.meet" % pid, "%s gives his name first (%s)" % [pid, plain.slice(0, 2)])
		check(not plain.has("heard.you.%s.deputy" % pid), "%s says nothing of a badge you don't wear" % pid)
		StoryState.set_fact("nolaw.deputy", true)
		var law := TownBarks.fitting("heard.you", c)
		check(not law.is_empty() and law[0] == "heard.you.%s.deputy" % pid, "%s: the badge first, once you wear it (%s)" % [pid, law.slice(0, 2)])
		StoryState.clear()
		var own := func(ids: Array) -> Array: return ids.filter(func(id: String) -> bool: return id.begins_with("heard.you.%s." % pid))
		c["day_kind"] = "ordinary"
		check((own.call(TownBarks.fitting("heard.you", c)) as Array).is_empty(), "%s: not on an ordinary night" % pid)
		c["day_kind"] = "payday"
		c["at"] = []
		check((own.call(TownBarks.fitting("heard.you", c)) as Array).is_empty(), "%s: not out of the saloon" % pid)


## The people's own passing lines from their cards (#1438, #2206) are said where they're true: the
## undertaker's own box at his shop, the landlady's carpet at the hotel, the store's book in the store.
func test_card_lines_are_said_where_they_are_true() -> void:
	var pools: Dictionary = _data().barks.pools
	var rows := {"undertaker.card.mine": ["undertaker", "undertaker"], "landlady.card.carpet": ["landlady", "hotel"],
			"livery.card.oats": ["liveryman", "livery"], "store.card.book": ["storekeeper", "store"],
			"store_wife.card.cash": ["store_wife", "store"], "smith.card.cherry": ["smith", "smith_door"]}
	for id: String in rows:
		var pid: String = rows[id][0]
		var c := _ctx(pid, {"pools": pools.get(pid, ["townsman"]), "spot": "work", "at": [rows[id][1]]})
		check(TownBarks.fitting("pass", c).has(id), "%s fits %s at %s" % [id, pid, rows[id][1]])
		c["at"] = ["saloon"]
		check(not TownBarks.fitting("pass", c).has(id), "%s isn't said in the saloon" % id)
		check(not TownBarks.fitting("pass", _ctx("x", {"spot": "work", "at": [rows[id][1]]})).has(id), "%s is nobody else's" % id)
	# Mr. Peck's lots are his alone, anywhere.
	check(TownBarks.fitting("pass", _ctx("townsman", {"pools": pools.get("townsman", [])})).has("peck.card.lots"), "Peck talks of his lots")
	check(not TownBarks.fitting("pass", _ctx("x")).has("peck.card.lots"), "and no other townsman does")


func test_nobody_says_news_he_does_not_hold() -> void:
	StoryState.set_fact("news.harlan", "split")
	for id: String in TownBarks.fitting("pass", _ctx("a")):
		check(not id.begins_with("harlan."), "no view of Harlan, no line of him (%s)" % id)
	check(TownBarks.fitting("pass", _ctx("a", {"view": "shot_a_man"})).has("harlan.split"), "holding it, the town's split is his to say")
	check(TownBarks.fitting("react.ring", _ctx("a", {"whom": false}))[0] == "react.who", "not knowing who: 'Who is it?'")
	check(TownBarks.fitting("react.ring", _ctx("a", {"whom": true}))[0] == "react.knows", "knowing: 'It's ...'")
	check(TownBarks.fitting("undertaker", _ctx("u", {"pools": ["undertaker"], "whom": true, "who_you": true}))[0] == "undertaker.yours", "the undertaker's 'Yours, Deputy?' with Harlan firing in his version")
	check(TownBarks.fitting("undertaker", _ctx("u", {"pools": ["undertaker"], "whom": false, "who_you": false}))[0] == "undertaker.stranger", "nobody knows him: the county pays")


func test_once_a_day_a_person_and_not_another_s_line_within_the_minute() -> void:
	var b := TownBarks.new({"same_line_s": 60.0})
	var c := _ctx("a", {"band": "warm", "hour": 8.0})
	var first := b.pick("pass", c, 2, 0.0)
	check(not first.is_empty() and first[0] == "day.morning", "a warm morning (%s)" % [first])
	var again := b.pick("pass", c, 2, 30.0)
	check(again.is_empty() or again[0] != "day.morning", "not twice in a day (%s)" % [again])
	var other := b.pick("pass", _ctx("b", {"band": "warm", "hour": 8.0}), 2, 40.0)
	check(other.is_empty() or other[0] != "day.morning", "nobody says it within the minute of another (%s)" % [other])
	var later := b.pick("pass", _ctx("c", {"band": "warm", "hour": 8.0}), 2, 70.0)
	check(not later.is_empty() and later[0] == "day.morning", "a minute on, another may (%s)" % [later])
	var next_day := b.pick("pass", c, 3, 9000.0)
	check(not next_day.is_empty() and next_day[0] == "day.morning", "the next day, his morning again (%s)" % [next_day])
	StoryState.set_fact("nolaw.deputy", true)
	check(not b.pick("pass", _ctx("d"), 3, 9100.0).is_empty(), "the badge first seen")
	check(b.said_ever.get("d", {}).has("deputy.first"), "'Deputy, is it' is once for good")
	check(not b.allowed("d", "deputy.first", 9, 99999.0), "never again")


func test_one_bark_a_group() -> void:
	var b := TownBarks.new({"group_m": 4.0, "group_clear_m": 10.0})
	b.block(Vector3(0, 0, 0))
	check(b.blocked(Vector3(2.5, 0, 1.0)), "the man beside him keeps quiet")
	check(not b.blocked(Vector3(6.0, 0, 0)), "the next group may")
	b.clear_far(Vector3(4.0, 0, 0))
	check(b.blocked(Vector3(1.0, 0, 0)), "you're still by them")
	b.clear_far(Vector3(20.0, 0, 0))
	check(not b.blocked(Vector3(1.0, 0, 0)), "you've gone on: next time they may")
	# #1184: you stand by a group a while, it speaks again (the gate stood minutes by men who'd said one line).
	var c := TownBarks.new({"group_again_s": 45.0})
	c.block(Vector3.ZERO, 100.0)
	check(c.blocked(Vector3(1.0, 0, 0), 130.0), "half a minute on, still quiet")
	check(not c.blocked(Vector3(1.0, 0, 0), 150.0), "you're still there after 45 s: another word")
	check(c.blocked(Vector3(1.0, 0, 0)), "(no clock given: as before)")


## §8's barks row: a 10-minute walk past a dozen men, each passed every 20 s: no line id twice from
## one person; nobody says news he doesn't hold; the groups one bark each pass.
func test_a_ten_minute_walk() -> void:
	StoryState.set_fact("nolaw.deputy", true)
	StoryState.set_fact("nolaw.sheriff", "dead")
	StoryState.set_fact("sheriff.care", "good")
	StoryState.set_fact("news.harlan", "split")
	var b := TownBarks.new(_data().barks)
	var pools: Dictionary = _data().barks.pools
	var men := ["barkeep", "storekeeper", "store_wife", "landlady", "loudmouth", "undertaker", "smith", "liveryman",
			"miner", "rancher", "drifter", "saloon_girl"]
	var views := ["stopped_a_killer", "shot_a_man", "", ""]
	var bands := ["warm", "wary", "cold", "afraid"]
	var by := {}
	var t := 0.0
	var n := 0
	while t < 600.0:
		for i in men.size():
			var pid: String = men[i]
			var c := _ctx(pid, {"pools": pools.get(pid, pools._default), "view": views[i % 4], "band": bands[(i / 2) % 4],
					"hour": 9.5 + t / 3600.0, "at": ["saloon"] if i % 3 == 0 else ["store"]})
			var l := b.pick("pass", c, 2, t + i * 0.5)
			if l.is_empty():
				continue
			n += 1
			if not by.has(pid):
				by[pid] = []
			check(not (by[pid] as Array).has(l[0]), "%s: %s not twice in the walk" % [pid, l[0]])
			by[pid].append(l[0])
			if String(l[0]).begins_with("harlan."):
				check(views[i % 4] != "", "%s holds the news he speaks (%s)" % [pid, l[0]])
		t += 20.0
	check(n >= 12, "the town spoke (%d lines in ten minutes)" % n)
	check(n < men.size() * 6, "and not without end (%d)" % n)


func test_regard_bands_from_his_own_news_and_the_facts() -> void:
	var r := TownRegard.new(null, _data().regard)
	check(r.band(&"x") == &"wary", "a man who holds nothing of him: wary (the man from up the creek)")
	r.view_of[&"a"] = "stopped_a_killer"
	check(r.band(&"a") == &"warm", "he stopped a killer: warm (%s)" % [r.opinions(&"a")])
	r.view_of[&"b"] = "shot_a_man"
	check(r.band(&"b") == &"cold", "he shot a man: cold (%s)" % [r.opinions(&"b")])
	r.view_of[&"c"] = "shot_a_man"
	r.shots_of[&"c"] = 3
	check(r.band(&"c") == &"afraid", "three men he has Harlan shooting: afraid (%s)" % [r.opinions(&"c")])
	StoryState.set_fact("sheriff.care", "left him")
	check(r.band(&"x") == &"cold", "he rode by the sheriff: cold (%s)" % [r.opinions(&"x")])
	StoryState.clear("sheriff.")
	StoryState.set_fact("nojustice.ending", "murder")
	check(r.band(&"undertaker") == &"cold" and r.band(&"x") == &"wary", "the surrendered man shot: the undertaker works it out, the rest don't")
	StoryState.clear("nojustice.")
	var o := r.town()
	var sum := 0.0
	for pid: StringName in r.people():
		sum += float(r.opinions(pid).trust)
	check(absf(float(o.trust) - sum / r.people().size()) < 0.001, "the town's the plain average")


func _man(at: Vector3, faces: Vector3) -> CivilianBrain:
	var man := HumanBody.new()
	man.body_model = &"storekeeper_s1_talking"
	man.person_id = &"m"
	man.rng_seed = 5
	man.has_gun = false
	var brain := CivilianBrain.new()
	brain.name = "Brain"
	brain.post = at
	brain.faces = faces
	man.add_child(brain)
	world.add_child(man)
	man.global_position = at
	man.face(faces)
	return brain


func _world() -> void:
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)


## What you see changes with his band: Harlan 4 m off, walking by; each band's show from the same
## start (facing the street, Harlan to his left).
func test_what_you_see_by_band() -> void:
	_world()
	var seen := {}
	for band: StringName in [&"warm", &"wary", &"cold", &"afraid"]:
		var b := _man(Vector3.ZERO, Vector3(0, 1.5, -5))
		var harlan := Node3D.new()
		world.add_child(harlan)
		harlan.global_position = Vector3(-4, 0, 0)
		harlan.rotation.y = PI / 2.0  # heading -X... past him
		await physics_frames(20)
		check(b.can_show(), "%s: calm at his post, he may show it" % band)
		var what: StringName = TownRegard.SHOWS[band]
		b.show_regard(what, harlan)
		var head := 0.0
		var yaw0 := b.body.global_rotation.y
		for i in (110 if band == &"afraid" else 70):
			await physics_frames(1)
			var off: Vector3 = b.body.pose_offsets.get(&"head", Vector3.ZERO)
			head = minf(head, off.x)
		var to_h := (harlan.global_position - b.body.global_position)
		to_h.y = 0.0
		var fwd := -b.body.global_basis.z
		fwd.y = 0.0
		var facing := fwd.normalized().dot(to_h.normalized())
		var moved := Vector2(b.body.global_position.x, b.body.global_position.z).length()
		seen[band] = [facing, moved, head]
		match band:
			&"warm":
				check(facing > 0.8 and head < -5.0, "warm: he turns to you and nods (facing %.2f, head %.1f)" % [facing, head])
			&"wary":
				check(b.body.pose_offsets.get(&"head", Vector3.ZERO).y < -20.0 or b.showing.is_empty(), "wary: his look slides off")
				check(absf(yaw0 - b.body.global_rotation.y) > 0.3, "wary: he looked your way first")
			&"cold":
				check(facing < 0.4, "cold: a turned shoulder (facing %.2f)" % facing)
			&"afraid":
				check(moved > 1.0 and head < -8.0, "afraid: out of your way, eyes down (moved %.2f m, head %.1f)" % [moved, head])
		b.body.queue_free()
		harlan.queue_free()
		await physics_frames(2)
	check(seen.warm[0] > seen.cold[0] + 0.4, "warm and cold don't look the same (%s)" % [seen])
	check(seen.afraid[1] > seen.warm[1] + 0.8, "only the afraid one gets out of the way (%s)" % [seen])


## #1184: an ordinary wary day has lines for every man by his job, and men have things to say to each other.
func test_an_ordinary_day_has_talk_for_every_man() -> void:
	var pools: Dictionary = _data().barks.pools
	for pid: String in ["storekeeper", "liveryman", "smith", "doctor", "drifter", "landlady", "saloon_girl", "barkeep", "loudmouth", "undertaker", "miner"]:
		var pl: Array = pools.get(pid, pools._default)
		var n := 0
		for h: float in [7.0, 12.0, 17.5]:
			for spot: String in ["stand", "lean", "work"]:
				n += TownBarks.fitting("pass", _ctx(pid, {"pools": pl, "hour": h, "spot": spot, "at": ["saloon", "store"]})).size()
		check(n >= 6, "%s has day lines on a wary day (%d)" % [pid, n])
		check(TownBarks.fitting("chat", _ctx(pid, {"pools": pl, "at": ["saloon"]})).size() >= 3, "%s has things to say to a neighbour" % pid)
	check(TownBarks.fitting("chat.reply", _ctx("x")).size() >= 8, "and answers for them")
	check(not TownBarks.fitting("knock", _ctx("s", {"pools": pools.storekeeper, "at": ["store"]})).is_empty(), "a knock's answer at the store, wary")
	for w: String in TownScript.words("day.store_last"):
		check(not w.contains("others before you"), "no 'others before you' with nobody there (%s)" % w)


## #1426: nobody hears the same words twice in a town day. Thirty men chatting in Harlan's hearing one
## day: never one line in the same words twice to him (the wording gives way to the next, else the line
## to another); the next day he may hear them again. Seeded: the wordings are by the speakers' ids.
func test_nobody_hears_a_chat_line_twice_in_a_day() -> void:
	var b := TownBarks.new({"same_line_s": 0.0})
	var heard := {}
	var said := 0
	for i in 30:
		var l := b.pick("chat", _ctx("man%d" % i, {"hearers": ["harlan"]}), 4, 100.0 * i)
		if l.is_empty():
			continue
		said += 1
		var k := TownBarks.key_of(String(l[0]), String(l[1]))
		check(not heard.has(k), "harlan heard %s twice (from man%d and %s)" % [l, i, heard.get(k, "")])
		heard[k] = "man%d" % i
		check(b.any_heard(["harlan"], k, 4), "counted as heard")
		check(not b.any_heard(["other"], k, 4), "only by who heard it")
	check(said >= 3, "the chat still talks (%d lines)" % said)
	var first := b.pick("chat", _ctx("man0", {"hearers": ["harlan"]}), 5, 9000.0)
	check(not first.is_empty(), "a new day: talk again (%s)" % [first])
	var saved := TownBarks.new()
	saved.from_dict(b.to_dict())
	check(saved.any_heard(["harlan"], TownBarks.key_of(String(first[0]), String(first[1])), 5), "what's heard is saved with the folk")
	# One wording heard: the next one on (a line with more than one).
	for id: String in TownScript.meta():
		if TownScript.words(id).size() < 2:
			continue
		var c := TownBarks.new()
		var w0 := c.words_for(id, 7, ["harlan"], 1)
		c.hear(["harlan"], TownBarks.key_of(id, w0), 1)
		var w1 := c.words_for(id, 7, ["harlan"], 1)
		check(w1 != "" and w1 != w0, "%s: the next wording once he's heard '%s' (%s)" % [id, w0, w1])
		break


func test_a_man_pushed_by_grumbles() -> void:
	# #1939 (PlayerGiveWay): a townsman nudged aside has a grumble; a woman hers; again and again, it's rude.
	var man := TownBarks.fitting("give_way.nudge", _ctx("m"))
	check(not man.is_empty() and man[0] == "give_way.nudge", "a townsman's grumble (%s)" % [man])
	var woman := TownBarks.fitting("give_way.nudge", _ctx("w", {"pools": ["townswoman"]}))
	check(not woman.is_empty() and woman[0] == "give_way.nudge.woman", "a woman's (%s)" % [woman])
	var rude := TownBarks.fitting("give_way.rude", _ctx("m"))
	check(not rude.is_empty() and rude[0] == "give_way.rude", "pushed by again: rude (%s)" % [rude])


## The street at dusk, on Sunday morning, and the men going home (#2233): each of its lines is picked by its own man at its hour, on its day,
## out of doors, and not three hours off it.
func test_the_streets_lines_are_picked_at_their_hours() -> void:
	var n := 0
	for id: String in TownScript.meta():
		if not (id.begins_with("dusk.") or id.begins_with("sunday.") or id.begins_with("silence.met.")):
			continue
		n += 1
		var l: Dictionary = TownScript.meta()[id]
		var c: Dictionary = l["if"]
		var day := String(c.get("day", "ordinary"))
		var mid := (float(c.hour[0]) + float(c.hour[1])) * 0.5
		var got := func(hour: float) -> bool:
			for k in 30:
				var b := TownBarks.new({})
				var r: Array = b.pick(String(c.on), _ctx("a", {"pools": [String(l.speaker)], "hour": fposmod(hour, 24.0), "day_kind": day}), k, 1000.0 * k)
				if not r.is_empty() and String(r[0]) == id:
					return true
			return false
		check(got.call(mid), "%s: said at %.1f" % [id, mid])
		check(not got.call(fposmod(float(c.hour[1]) + 3.0, 24.0)), "%s: and not three hours after its time" % id)
	check(n == 14, "the fourteen of them (%d)" % n)
