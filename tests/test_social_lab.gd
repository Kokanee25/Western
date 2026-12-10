extends TestCase
## The social lab (#1423, experiments/social_lab/): the town's minds run headless from the game's own
## classes on tokens, every rule checked each step. A short run (a few town days, two seeds) must run
## through with no script error and break none of the rules the game holds today; the rules it doesn't
## hold yet are the lab's findings (README.md, each an issue), listed here so a new kind of failure shows.

## Rules the game breaks today (the lab's findings): counted in the report, not failed here.
const KNOWN := {
	"slot_blank": "#1428: a told version without who fills {who} with nothing (\"The  sang out\")",
	"sensed_unseen": "#1428: Sarge's jibe kept by men through a wall",
	"regard_wrong_way": "#1428: fear falls when Harlan's shot hits",
}


func test_a_short_run_keeps_the_rules() -> void:
	var run: GDScript = load("res://experiments/social_lab/lab_run.gd")
	for s: int in [1, 2]:
		var out: Dictionary = run.run(s, 4, self)
		await physics_frames(2)
		check(int(out.days) == 4, "seed %d ran its days" % s)
		var agg: Dictionary = out.agg
		check(int(agg.kinds.values().reduce(func(a: int, n: int) -> int: return a + n, 0)) == 4, "seed %d: a kind for each day" % s)
		check(not (agg.lines as Dictionary).is_empty(), "seed %d: lines were said in Harlan's hearing" % s)
		check(not (agg.encounters as Dictionary).is_empty(), "seed %d: men met" % s)
		check((agg.acts as Dictionary).has("the_sheriff"), "seed %d: the table started the first act (%s)" % [s, agg.acts])
		for rule: String in agg.checks:
			if KNOWN.has(rule):
				continue
			var first := ""
			for f: Dictionary in out.fails:
				if String(f.rule) == rule:
					first = "day %s %s: %s" % [f.day, f.hour, f.text]
					break
			check(false, "seed %d broke '%s' %d times (%s)" % [s, rule, agg.checks[rule], first])


func test_the_tokens_are_the_games_classes() -> void:
	var tokens: GDScript = load("res://experiments/social_lab/lab_tokens.gd")
	var b: Object = tokens.Body.new()
	check(b is HumanBody, "a token man is a HumanBody")
	(b as Node).free()
	var h: Player = tokens.Harlan.make()
	check(h is Player, "the stand-in Harlan is a Player")
	h.free()


## #1434: ties are data (docs/story/people.json `ties`), read both ways.
func test_ties_come_from_the_cards() -> void:
	var run: GDScript = load("res://experiments/social_lab/lab_run.gd")
	var t: RefCounted = run.make(1, self)
	check(t.tie(&"storekeeper", &"store_wife") == "family", "the storekeeper's wife is family (%s)" % t.tie(&"storekeeper", &"store_wife"))
	check(t.tie(&"loudmouth", &"barkeep") == "owes", "the loudmouth owes the barkeep (%s)" % t.tie(&"loudmouth", &"barkeep"))
	check(t.tie(&"barkeep", &"loudmouth") == "owed", "and the barkeep is owed (%s)" % t.tie(&"barkeep", &"loudmouth"))
	check(t.tie(&"runner", &"doctor") == "works_for", "the runner works for the doctor")
	check(t.tie(&"cowboy", &"undertaker") == "stranger", "no tie is a stranger")
	t.close()
	await physics_frames(2)


## #1434: with `proposed`, the people who have a card and no body run from their cards' day_blocks, in
## this run's copy of the roster only; every block names a place the lab knows; the rules hold as before.
func test_the_proposed_people_run_from_their_cards() -> void:
	var town: GDScript = load("res://experiments/social_lab/lab_town.gd")
	var run: GDScript = load("res://experiments/social_lab/lab_run.gd")
	town.set("proposed", true)
	var out: Dictionary = run.run(1, 2, self)
	town.set("proposed", false)
	await physics_frames(2)
	check((out.people as Array).size() >= 45, "the proposed people joined (%d in the run)" % (out.people as Array).size())
	check((out.people as Array).has(&"depot_agent") or (out.people as Array).has("depot_agent"), "the depot agent among them")
	check(not (out.agg.oddities as Dictionary).has("no place"), "every block names a place the lab knows")
	for rule: String in out.agg.checks:
		check(KNOWN.has(rule), "with the proposed people, '%s' broke %d times" % [rule, out.agg.checks[rule]])
	var roster: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://config/valley_folk.json"))
	for p: Dictionary in roster.people:
		check(String(p.id) != "depot_agent", "the roster file itself has no proposed man")


## #1430: a load goes on as the day would have. Saved mid-day (day 2, 15:00) through the save file
## and loaded into a fresh town (FolkSave.load_minds, the game's own), each piece a save once left
## out comes back: the folk's clock and run seed, a man's round leg, a talk set's count, the news'
## dice and who's just told, a line said a minute ago, the drunk's day. A save without them loads
## fresh. And the whole save check: seed 1 saved on day 3 at 15:00 goes on the same as carried on.
func test_a_load_goes_on_the_same() -> void:
	const SLOT := "test_load_same"
	var run: GDScript = load("res://experiments/social_lab/lab_run.gd")
	var a: RefCounted = run.make(2, self)
	a.run(1)
	a.run_day(2, 0, 40)
	var f: ValleyFolk = a.folk
	# One of each, set where the day left it empty (a run's own values otherwise).
	f._said_n["test.set"] = 2
	f._said_by[&"doctor"] = 3
	f.news.began_telling(&"doctor")
	f.barks.last_said["test.line"] = f._ran - 10.0
	f.drunk._news_day = 2
	f.drunk.met = true
	f.drunk._met_s = 12.5
	f.drunk.last_jibe_s = f._ran - 3.0
	f.news._rng.randf()
	check(not f._legs.is_empty(), "men are on their rounds at 15:00")
	var leg_id: Variant = f._legs.keys()[0]
	var want := {"ran": f._ran, "seed": f.run_seed, "leg": f._legs[leg_id].duplicate(), "rng": f.news._rng.state,
			"began": float(f.news._began[&"doctor"])}
	SaveGame.write({"version": SaveGame.VERSION, "folk": f.save_dict()}, SLOT)
	a.close()
	await physics_frames(2)
	var back: Dictionary = SaveGame.read(SLOT)
	for ext: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SaveGame.path_of(SLOT) + ext):
			DirAccess.remove_absolute(SaveGame.path_of(SLOT) + ext)
	check(back.has("folk"), "the save reads back")
	if not back.has("folk"):
		return
	var b: RefCounted = run.make(2, self)
	var g: ValleyFolk = b.folk
	g.run_seed = 999
	g._ran = 0.0
	g.saver.load_minds(back.folk)
	check_eq(g._ran, float(want.ran), "the folk's clock")
	check_eq(g.run_seed, int(want.seed), "the run's seed")
	check(SaveGame.differences(g._legs.get(leg_id, {}), want.leg).is_empty(), "%s's round leg (%s / %s)" % [leg_id, g._legs.get(leg_id), want.leg])
	check_eq(int(g._said_n.get("test.set", 0)), 2, "a talk set's count")
	check_eq(int(g._said_by.get(&"doctor", 0)), 3, "how often a man has spoken")
	check_eq(g.news._rng.state, int(want.rng), "the news' dice, not reseeded")
	check_eq(float(g.news._began.get(&"doctor", -INF)), float(want.began), "who's just told something")
	check(not g.news.paced(&"doctor"), "and he isn't paced again at once")
	check_eq(float(g.barks.last_said.get("test.line", -INF)), float(want.ran) - 10.0, "a line said ten seconds ago")
	check(g.drunk.met and g.drunk._news_day == 2 and is_equal_approx(g.drunk._met_s, 12.5), "the drunk's day (met, his news, how long)")
	check_eq(g.drunk.last_jibe_s, float(want.ran) - 3.0, "his last jibe")
	# An older save without them: a fresh town's.
	var old: Dictionary = (back.folk as Dictionary).duplicate(true)
	for k: String in ["ran", "run_seed", "legs", "said_n", "said_by"]:
		old.erase(k)
	for k: String in ["rng", "began"]:
		(old.news as Dictionary).erase(k)
	(old.barks as Dictionary).erase("last_said")
	for k: String in ["jibe_news_day", "met", "met_s", "away", "last_jibe_s"]:
		(old.drunk as Dictionary).erase(k)
	g.saver.load_minds(old)
	check(g._legs.is_empty() and g._said_n.is_empty() and g.news._began.is_empty() and g.barks.last_said.is_empty(), "an old save: no rounds, talk or pacing yet")
	check(not g.drunk.met and g.drunk._news_day == -1 and g.drunk.last_jibe_s == -INF, "an old save: the drunk's day fresh")
	b.close()
	await physics_frames(2)
	var res: Dictionary = run.save_check(1, 3, 40, self)
	await physics_frames(2)
	check_eq(String(res.get("game_save", "")), "same", "seed 1 saved on day 3 at 15:00 goes on the same as carried on")
	StoryState.wipe()
