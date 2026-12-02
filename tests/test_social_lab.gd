extends TestCase
## The social lab (#1423, experiments/social_lab/): the town's minds run headless from the game's own
## classes on tokens, every rule checked each step. A short run (a few town days, two seeds) must run
## through with no script error and break none of the rules the game holds today; the rules it doesn't
## hold yet are the lab's findings (README.md, each an issue), listed here so a new kind of failure shows.

## Rules the game breaks today (the lab's findings): counted in the report, not failed here.
const KNOWN := {
	"heard_twice": "#1426: the same words heard again in a town day (same_line_s is real seconds)",
	"verb_unanswered": "#1433: Sarge's answers run dry in a day (the drunk tank's merge); a draw or aim nobody sees (the arrest is answered since #1433's first merge)",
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
