extends TestCase
## Lines picked from facts that were wrong or stale (#1529, the whole-slice playtest of 2026-12-03):
## - a pot names the man it came off, and only a man sat at it ("won a pot off Earl" never after his
##   death); "Cleaned the table out" only for a pot that did (TownScript's wording `need`);
## - the cheat line from the man who caught it says "I", never "Me";
## - a man awake on the floor (kicked out of his chair) isn't "a man down"; out cold, he is;
## - a covered man says a covered man's line, never "...They gone?";
## - the room's idle talk held for a while after a man's shot near it;
## - the news keeps the road a deed was done on (the East Road, not "the street").
## (G's words at the drunk and at the unarmed: test_town_drunk's walk to the jail; seen_from from the
## table, up on your feet: test_no_law_murder's going for Cody.)

var world: Node3D
var news: TownNews
var spoke: Array = []


func before_each() -> void:
	StoryState.clear("news.")
	spoke = []
	if not Events.spoke.is_connected(_on_spoke):
		Events.spoke.connect(_on_spoke)
	world = Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	news = TownNews.new()


func after_each() -> void:
	if Events.spoke.is_connected(_on_spoke):
		Events.spoke.disconnect(_on_spoke)
	StoryState.clear("news.")
	world.queue_free()
	news = null
	await physics_frames(2)


func _on_spoke(who: Node, text: String) -> void:
	spoke.append([who, text])


func _man(id: String, at: Vector3) -> CivilianBrain:
	var man := HumanBody.new()
	man.body_model = &"storekeeper_s1_talking"
	man.person_id = StringName(id)
	man.rng_seed = 7
	man.has_gun = false
	var brain := CivilianBrain.new()
	brain.name = "Brain"
	brain.post = at
	brain.faces = at + Vector3.FORWARD
	man.add_child(brain)
	world.add_child(man)
	man.global_position = at
	news.join(brain)
	return brain


## 1. Every wording of the pot line, by every seed: "off Earl" only with Earl at the table, "Cleaned the
## table out" only for a pot that did; and through the news, a pot won with Earl gone names neither.
func test_a_pot_names_whom_it_came_off() -> void:
	for seed_value in 24:
		var plain := TownScript.pick(["news.cards.won_pot"], seed_value, {"who": "the deputy", "at": "right here"}, [])
		check(plain == "", "a small pot off the drifter has no wording of these (seed %d: %s)" % [seed_value, plain])
		var earl := TownScript.pick(["news.cards.won_pot"], seed_value, {"who": "the deputy", "at": "right here"}, ["off_earl"])
		check("off Earl" in earl, "off Earl: his wording (seed %d: %s)" % [seed_value, earl])
		var big := TownScript.pick(["news.cards.won_pot"], seed_value, {"who": "the deputy", "at": "right here"}, ["cleaned", "off_drifter"])
		check("Cleaned the table out" in big, "a big pot: cleaned out (seed %d: %s)" % [seed_value, big])
	var drifter := _man("drifter", Vector3.ZERO)
	var girl := _man("saloon_girl", Vector3(1.5, 0, 0))
	await physics_frames(2)
	# Day 3's evening (Earl shot on day 1): two chips off the drifter and the girl, sat at it.
	news.table(&"won_pot", {"men": [drifter.body, girl.body], "pot": 2, "cleaned": false}, Vector3.ZERO)
	var r: Dictionary = news.records[-1]
	check_eq(r.get("off", []), ["drifter", "saloon_girl"], "the pot came off the men at the table")
	for pid: StringName in [&"drifter", &"saloon_girl"]:
		var line := news.line_of(pid, int(r.id), &"barkeep")
		check(line != "" and not "Earl" in line and not "Cleaned" in line, "%s's telling names no Earl and no cleaned table (%s)" % [pid, line])
	# To his face, from a man who wasn't at it, of a small pot: neither "off us" nor "clean up" (the drifter,
	# by the bar, said "Saw you clean up at cards" of a pot of four).
	for seed_value in 12:
		var to_him := TownScript.pick(["news.cards.won_pot.you"], seed_value, {"at": "right here"}, [])
		check(to_him == "", "no '.you' wording fits a small pot he had no part in (%s)" % to_him)
	check("off us" in TownScript.pick(["news.cards.won_pot.you"], 0, {"at": "right here"}, ["off_me"]), "'off us' from a man it came off")
	check(TownNews.facts_of({"off": ["drifter"]}, &"drifter").has("off_me"), "off_me for the man himself")
	# With Earl sat at it and a big pot: the wordings may say so.
	var earl_man := _man("earl", Vector3(-1.5, 0, 0))
	await physics_frames(2)
	news.table(&"won_pot", {"men": [drifter.body, girl.body, earl_man.body], "pot": 9, "cleaned": true}, Vector3.ZERO)
	var v := news.version_of(&"saloon_girl", int(news.records[-1].id))
	check(TownNews.facts_of(v).has("off_earl") and TownNews.facts_of(v).has("cleaned"), "her version holds both (%s)" % [TownNews.facts_of(v)])


## 2. The cheat caught: the man who caught it says "I caught him at it", never "Me caught him".
func test_the_catcher_says_i() -> void:
	var said_i := false
	for i in 30:
		var pid := StringName("drifter_%d" % i)
		var r := news._new_record(&"rough", Vector3.ZERO)
		r["rough"] = true
		r["cards"] = &"cheated"
		r.who = TownNews.HARLAN
		r.whom = pid
		var v := news._version(pid, r, &"saw")
		v["rough"] = true
		v["cards"] = &"cheated"
		v.who = TownNews.HARLAN
		v.whom = pid
		v.where = "the saloon"
		var line := news.line_of(pid, int(r.id), &"barkeep")
		check(not "Me caught" in line and not "me caught" in line, "no 'Me caught' (%s)" % line)
		said_i = said_i or "I caught him at it" in line
	check(said_i, "and the wording that names him says 'I'")


## 3. Kicked out of his chair, awake on the boards: no "man down" (nobody's news yet); out cold, he is.
func test_awake_on_the_floor_isnt_a_man_down() -> void:
	var earl := _man("earl", Vector3.ZERO)
	var by := _man("barkeep", Vector3(2, 0, 0))
	await physics_frames(3)
	earl.body.go_limp()
	await physics_frames(2)
	check(not news.records.any(func(r: Dictionary) -> bool: return r.whom == &"earl"), "a fall awake makes no record (%s)" % [news.records])
	news.saw_down(by, earl.body)
	check(news.version_of(&"barkeep", 1).is_empty(), "and seeing him there isn't news")
	earl.body.physiology.concussion = 60.0  # (out cold)
	news.saw_down(by, earl.body)
	var r := news._record_of(&"earl")
	check(not r.is_empty() and r.what == &"down", "out cold: a man down (%s)" % [r])


## 6. A gun still on him as it goes quiet: a covered man's words, not "...They gone?".
func test_a_covered_man_says_so() -> void:
	var b := _man("storekeeper", Vector3.ZERO)
	await physics_frames(3)
	for i in 6:
		b._since_said = 100.0
		b._said_at.clear()
		b._aimed = 0.5
		b.say_relief()
	var lines: Array = spoke.map(func(s: Array) -> String: return String(s[1]))
	check(not lines.is_empty(), "he says something")
	for l: String in lines:
		check(CivilianBrain.LINES[&"covered"].has(l), "a covered man's line (%s)" % l)
		check(not "gone" in l, "never 'They gone?' (%s)" % l)


## 7. A man shot near the room: its idle talk held (the saloon girl's "dead as a doornail") a while.
func test_no_idle_talk_by_a_fresh_killing() -> void:
	var ctx := {"pid": "saloon_girl", "pools": ["saloon_girl"], "band": "wary", "view": "", "hour": 14.0, "day_kind": "ordinary",
			"spot": "lean", "at": ["saloon"], "shaken": false, "indoors": true, "opinion": {}}
	check(TownBarks.fitting("pass", ctx).has("girl.day"), "an ordinary afternoon: her idle line fits")
	var r := news._new_record(&"killing", Vector3.ZERO)
	r.whom = &"earl"
	check(news.grim_near(Vector3(12, 0, 0)), "a killing 12 m off a moment ago: grim")
	check(not news.grim_near(Vector3(120, 0, 0)), "120 m off: not")
	ctx["grim"] = true
	var idle := TownBarks.fitting("pass", ctx).filter(func(id: String) -> bool: return TownBarks.idle("pass", TownScript.meta()[id]["if"]))
	check(idle.is_empty(), "no idle line by it (%s)" % [idle])
	# A record from before GRIM_S is history.
	r.frame = Engine.get_physics_frames() - int((TownNews.GRIM_S + 5.0) * Engine.physics_ticks_per_second)
	check(not news.grim_near(Vector3(12, 0, 0)), "past %d s: not" % int(TownNews.GRIM_S))


## 9. A deed out on the East Road is the East Road's (the sheriff's shooting went round as "the street").
func test_the_roads_by_name() -> void:
	var lay := ValleyLayout.main()
	var line := ValleyLayout.xz_line(lay.road("east_road").get("line"))
	var mid := (line[line.size() / 2] + line[line.size() / 2 + 1]) * 0.5
	var fetch := FetchHelp.new()
	check_eq(fetch.road_name(Vector3(mid.x, 0, mid.y)), "the East Road", "on the East Road")
	check_eq(fetch.road_name(Vector3(mid.x, 0, mid.y) + Vector3(3, 0, 4)), "the East Road", "by it")
	check_eq(fetch.road_name(Vector3(99999, 0, 99999)), "the street", "nowhere: as before")
