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
