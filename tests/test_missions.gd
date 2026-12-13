extends TestCase
## The Missions table (#1329; config/missions.json, src/missions/missions.gd): each act starts from
## its facts and not before; a plain start brings the road; each dawn the table's asked; a load after
## the funeral brings No Justice's camp at its hour; a mistyped flag is caught; the retries go through it.

const SLOT := "test_missions"

var holder: Node
var valley: ValleyWorld


func before_each() -> void:
	StoryState.wipe()
	Missions.forced = null
	Missions.again_on_load = &""


func after_each() -> void:
	Missions.forced = null
	Missions.again_on_load = &""
	StoryState.wipe()
	SaveGame.pending = {}
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func _clock() -> DayCycle:
	return valley.get_node(^"DayCycle") as DayCycle


func _moments(kind: Variant) -> Array:
	return get_tree().get_nodes_in_group(&"moment").filter(func(n: Node) -> bool: return is_instance_of(n, kind) and not (n as Moment).done)


func _ids(due: Array) -> Array:
	return due.map(func(d: Dictionary) -> String: return String(d.id))


## No Law played through to the funeral, on `funeral_day` (the sheriff dead the day before).
func _through_the_funeral(funeral_day: int) -> void:
	StoryState.set_fact("sheriff.care", "good", 1, 7.4)
	StoryState.set_fact("nolaw.murder", "done", 1, 22.1)
	StoryState.set_fact("nolaw.morning", true, 2, 5.0)
	StoryState.set_fact("nolaw.earl", "undertaker", 2, 6.0)
	StoryState.set_fact("nolaw.sheriff", "dead", funeral_day - 1, 9.0)
	StoryState.set_fact("nolaw.deputy", true, funeral_day - 1, 9.0)
	StoryState.set_fact("nolaw.revolver", "given", funeral_day - 1, 9.0)
	StoryState.set_fact("nolaw.funeral", "attended", funeral_day, 10.0)


# --- The table ------------------------------------------------------------------------------------

func test_the_table_is_whole() -> void:
	var ids := {}
	var flags := {}
	for a: Dictionary in Missions.acts():
		var id := String(a.get("id", ""))
		check(id != "" and not ids.has(id), "an act with its own id (%s)" % id)
		ids[id] = true
		check(a.has("needs") and a.has("sets") and a.has("by"), "%s names its facts, what it sets and who starts it" % id)
		check(String(a.by) in ["table", "folk", "chain", "free", "flag"], "%s: a known starter (%s)" % [id, a.by])
		if a.has("flag"):
			check(not flags.has(a.flag), "%s's flag is its own" % id)
			flags[a.flag] = true
		var how := String(a.get("start", ""))
		if how == "moment":
			check(FileAccess.file_exists("res://config/moments/%s.json" % a.moment), "%s's moment is there (%s)" % [id, a.moment])
		elif how != "" and how != "own":
			check(ValleyWorld.new().has_method(how), "%s's start is the valley's (%s)" % [id, how])
	for want: String in ["the_sheriff", "no_law_night", "no_law_day", "funeral", "evening", "no_justice_camp", "no_justice_hideout", "no_justice_cabin"]:
		check(ids.has(want), "the slice's act %s is in it" % want)
	# The flags the game has always taken all name an act.
	for f: String in ["sheriff", "no_law", "sheriff_dies", "funeral", "no_justice", "no_justice_hideout", "no_justice_cabin", "coach", "farmhouse"]:
		check(not Missions.by_flag(f).is_empty(), "--mission=%s names an act" % f)


func test_a_mistyped_flag_is_caught() -> void:
	var args := PackedStringArray(["--world=valley", "--mission=no_lw", "--mission=sheriff"])
	check_eq(Array(Missions.unknown_flags(args)), ["no_lw"], "the typo, not the good one")
	check(Missions.unknown_flags(PackedStringArray(["--mission=no_justice_cabin"])).is_empty(), "a good one passes")
	var camp := Missions.by_flag("no_justice")
	check_eq(Missions.flag_opts(camp, PackedStringArray(["--mission=no_justice"])), {"set_up": true}, "its flag sets it up")
	check_eq(Missions.flag_opts(camp, PackedStringArray(["--mission=no_justice", "--followed"])), {"set_up": true, "followed": true}, "with its extra")


func test_when_the_table_is_asked() -> void:
	check(Missions.on(PackedStringArray(), false), "a plain start in a window")
	check(not Missions.on(PackedStringArray(), true), "not headless (the tests, the benches)")
	check(not Missions.on(PackedStringArray(["--mission=no_law"]), false), "not on a story start")
	check(not Missions.on(PackedStringArray(["--dev-bridge"]), false), "not under the bridge")
	check(not Missions.on(PackedStringArray(["--smoke-test"]), false), "not in the smoke test")
	check(Missions.on(PackedStringArray(["--dev-bridge", "--missions"]), true), "--missions: on anyway")
	check(not Missions.on(PackedStringArray(["--no-missions"]), false), "--no-missions: off")


## Each act from its facts, and not before: the story walked through the slice a fact at a time.
func test_each_act_starts_from_its_facts_and_not_before() -> void:
	check_eq(_ids(Missions.due(&"start", 1)), ["the_sheriff"], "a new game: the road")
	check_eq(Missions.now(1), &"the_sheriff", "the story's at the road")
	check(Missions.due(&"dawn", 1).is_empty(), "dawn brings nothing else")
	StoryState.set_fact("sheriff.care", "left him", 1, 7.0)
	check(Missions.due(&"start", 1).is_empty(), "the road done: not again")
	check_eq(Missions.now(1), &"no_law_night", "then No Law's night")
	StoryState.set_fact("nolaw.murder", "done", 1, 22.0)
	check_eq(Missions.now(2), &"no_law_day", "the murder done: day 2")
	StoryState.set_fact("nolaw.sheriff", "dead", 2, 9.0)
	check(not Missions.ready(Missions.act(&"funeral"), 2), "no funeral the day he died")
	check(Missions.ready(Missions.act(&"funeral"), 3), "the funeral the day after")
	check_eq(Missions.now(3), &"funeral", "the story's at it")
	StoryState.set_fact("nolaw.funeral", "attended", 3, 10.0)
	check_eq(Missions.now(3), &"evening", "the funeral's day: free roam")
	for w: StringName in [&"dawn", &"load"]:
		check(Missions.due(w, 3).is_empty(), "no camp the funeral's day (%s)" % w)
	check_eq(_ids(Missions.due(&"dawn", 4)), ["no_justice_camp"], "the day after: the camp")
	check(not (Missions.due(&"dawn", 4)[0] as Dictionary).now, "at its hour, not at once")
	check(Missions.in_hours(Missions.act(&"no_justice_camp"), 10.6) and not Missions.in_hours(Missions.act(&"no_justice_camp"), 9.0), "its hour: from 10:30")
	StoryState.set_fact("nojustice.met", "nod", 4, 10.7)
	check(Missions.due(&"dawn", 5).is_empty(), "met Joe: not the camp again")
	check(Missions.due(&"load", 4).is_empty(), "mid-camp, nothing to bring")
	StoryState.set_fact("nojustice.trail", "hideout", 4, 12.0)
	var h := Missions.due(&"load", 4)
	check_eq(_ids(h), ["no_justice_hideout"], "a load on the trail: the hideout again")
	check(h.size() == 1 and (h[0] as Dictionary).now and (h[0] as Dictionary).opts == {"set_up": true, "arrive": true, "world_kept": true}, "at once, as its retry, on the save's world")
	check(Missions.due(&"dawn", 5).is_empty(), "but dawn doesn't drag you there")
	StoryState.set_fact("nojustice.hideout", "left", 4, 12.5)
	check_eq(_ids(Missions.due(&"load", 4)), ["no_justice_hideout"], "rode off from it: it waits")
	StoryState.set_fact("nojustice.hideout", "fought", 4, 13.0)
	StoryState.set_fact("nojustice.kett", "holed_up", 4, 13.0)
	var c := Missions.due(&"load", 4)
	check_eq(_ids(c), ["no_justice_cabin"], "fought: the cabin")
	check(c.size() == 1 and (c[0] as Dictionary).opts.get("kett") == "holed_up", "Kett as the story left him (%s)" % [c])
	StoryState.set_fact("nojustice.ending", "arrest", 4, 13.5)
	for w: StringName in [&"start", &"dawn", &"load"]:
		check(Missions.due(w, 5).is_empty(), "No Justice over: nothing (%s)" % w)


func test_a_retry_goes_through_the_table() -> void:
	Missions.again(&"no_justice_cabin")
	check_eq(Missions.again_on_load, &"no_justice_cabin", "kept for the reload")
	check_eq(Missions.take_again(), &"no_justice_cabin", "taken once")
	check_eq(Missions.take_again(), &"", "then gone")
	GameReset.clear_for_retry()
	Missions.again(&"coach")
	GameReset.clear_for_retry()
	check_eq(Missions.again_on_load, &"coach", "a retry's reload keeps it")
	GameReset.clear_statics()
	check_eq(Missions.again_on_load, &"", "a new game doesn't")


# --- In the valley --------------------------------------------------------------------------------

## A new game: the road, at Harlan's homestead mid-morning (#1869).
func test_a_plain_start_brings_the_road() -> void:
	Missions.forced = true
	await _valley()
	var ok := await wait_until(func() -> bool: return not _moments(SheriffOnRoad).is_empty(), 60 * 3)
	check(ok, "the road's begun (%s)" % [valley.missions_started])
	if not ok:
		return
	check_eq(valley.missions_started[0][2], &"the_sheriff", "the table started it")
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var home := ValleyLayout.main().place_at("harlan_homestead")
	check(Vector2(p.global_position.x, p.global_position.z).distance_to(home) < 15.0, "at Harlan's place")
	check(_clock().time_of_day > 9.5 and _clock().time_of_day < 10.6, "mid-morning (%.2f)" % _clock().time_of_day)
	check(p.lacks.has(&"revolver"), "unarmed")


## With the table off (the tests, the benches): a plain valley starts nothing.
func test_off_it_starts_nothing() -> void:
	await _valley()
	await physics_frames(20)
	check(_moments(Moment).is_empty(), "no scene")
	check(valley.missions_started.is_empty(), "nothing started")


## Dawn asks the table: the night after the funeral, the camp's due today at its hour.
func test_dawn_asks_the_table() -> void:
	_through_the_funeral(3)
	Missions.forced = true
	await _valley()
	await physics_frames(10)
	check(valley.missions_started.is_empty(), "nothing at the start: the story's past the road (%s)" % [valley.missions_started])
	var c := _clock()
	c.day = 3
	c.set_time(23.5)
	check(valley.missions_due.is_empty(), "nothing due the funeral's night")
	c.pass_hours(7.0)
	check_eq(c.day, 4, "the next day")
	check_eq(_ids(valley.missions_due), ["no_justice_camp"], "dawn: the camp's due")
	await physics_frames(60)
	check(_moments(NoJusticeCamp).is_empty(), "not before its hour")


## A load after the funeral brings No Justice's camp at its hour (the save's story read by the table).
func test_a_load_after_the_funeral_brings_the_camp_at_its_hour() -> void:
	_through_the_funeral(3)
	await _valley()
	var c := _clock()
	c.day = 4
	c.set_time(PlayerSleep.WAKE_HOUR)
	await physics_frames(5)
	var d := SaveGame.capture(get_tree())
	holder.queue_free()
	holder = null
	await physics_frames(3)
	GameReset.clear_statics()
	check(not StoryState.has_fact("nolaw.funeral"), "a fresh start forgets")
	GameReset.clear_for_load(d)
	check(StoryState.has_fact("nolaw.funeral"), "the save's story put back")
	Missions.forced = true
	SaveGame.last_load = {}
	await _valley()
	await wait_until(func() -> bool: return not SaveGame.last_load.is_empty(), 120)
	check(not SaveGame.last_load.is_empty(), "the save's on")
	check_eq(_clock().day, 4, "day 4")
	check_eq(_ids(valley.missions_due), ["no_justice_camp"], "the load asked the table: the camp's due")
	check(_moments(SheriffOnRoad).is_empty(), "not the road")
	await physics_frames(30)
	check(_moments(NoJusticeCamp).is_empty(), "not at dawn")
	_clock().set_time(10.6)
	var ok := await wait_until(func() -> bool: return not _moments(NoJusticeCamp).is_empty(), 60 * 3)
	check(ok, "at its hour, the camp (%s)" % [valley.missions_started])
	if ok:
		check_eq(valley.missions_started.back()[2], &"no_justice_camp", "started by the table")
		check_eq(valley.missions_started.back()[3], "hour", "at its hour")
		check(valley.missions_due.is_empty(), "once")
