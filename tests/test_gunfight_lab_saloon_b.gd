extends TestCase
## The gunfight lab's saloon B arena (C1, #1349; experiments/gunfight_lab/scenarios.json `saloon_b`):
## its places are in the bar room, on its floor, clear of the posts and the card tables, apart enough
## to be a fight, and the play keys' runs cover both starts and both variants. Data only: the fight
## itself is the lab's (run.py in the valley), not a unit test's.

const SCENARIOS := "res://experiments/gunfight_lab/scenarios.json"
const Play := preload("res://experiments/gunfight_lab/play.gd")
## A man's feet this near a post's centre (m) stand in it (8x8 posts: 0.1 m half-width, his 0.3).
const POST_CLEAR := 0.6
## ... or this near a card table's centre (its top and the chairs round it).
const TABLE_CLEAR := 0.9
## You and each of them at least this far apart (m) as it starts.
const APART := 4.0


func _scen() -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SCENARIOS))
	return (data.scenarios as Dictionary).get("saloon_b", {})


func _spec(s: Dictionary) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(String(s.spec)))


func _places(s: Dictionary) -> Dictionary:
	var out := {}
	for k: String in s.starts:
		out["you at " + k] = s.starts[k].at
	for k: String in s.gang:
		out[k] = s.gang[k].at
	return out


func test_it_is_in_the_valleys_saloon_b() -> void:
	var s := _scen()
	check(not s.is_empty(), "scenarios.json has saloon_b")
	check_eq(String(s.get("world", "")), "valley", "saloon_b is set in the valley")
	check_eq(String(s.get("hall", "")), "saloon", "in the hall the folk call saloon (lot `saloon`)")
	check(FileAccess.file_exists(String(s.spec)), "its spec is there")
	check_eq((s.gang as Dictionary).keys().size(), 3, "the three gunmen")
	check((s.starts as Dictionary).has("door") and (s.starts as Dictionary).has("table"), "you at the door or the card table")


func test_everyone_stands_on_the_bar_rooms_floor_clear_of_posts_and_tables() -> void:
	var s := _scen()
	var spec := _spec(s)
	var r: Array = s.room_rect
	var tables: Array = []
	for f: Dictionary in spec.furniture:
		if f.has("at") and String(f.get("level", "ground")) == "ground":   # (#1917: the card room's table is upstairs)
			tables.append(Vector2(float(f.at[0]), float(f.at[1])))
	var posts: Array = []
	for p: Array in spec.posts.free:
		posts.append(Vector2(float(p[0]), float(p[1])))
	var places := _places(s)
	for who: String in places:
		var a: Array = places[who]
		var at := Vector2(float(a[0]), float(a[2]))
		check(at.x > r[0] + 0.3 and at.x < r[2] - 0.3 and at.y > r[1] + 0.3 and at.y < r[3] - 0.3, "%s is in the bar room (%s)" % [who, at])
		check_near(float(a[1]), float(s.floor), 0.01, "%s is on its floor" % who)
		for p: Vector2 in posts:
			check(at.distance_to(p) >= POST_CLEAR, "%s clear of the post at %s (%.2f m)" % [who, p, at.distance_to(p)])
		for t: Vector2 in tables:
			check(at.distance_to(t) >= TABLE_CLEAR, "%s clear of the table at %s (%.2f m)" % [who, t, at.distance_to(t)])


func test_you_start_apart_from_each_of_them() -> void:
	var s := _scen()
	for k: String in s.starts:
		var y: Array = s.starts[k].at
		for g: String in s.gang:
			var m: Array = s.gang[g].at
			var d := Vector2(float(y[0]) - float(m[0]), float(y[2]) - float(m[2])).length()
			check(d >= APART, "you at the %s and %s %.1f m apart" % [k, g, d])


func test_the_play_keys_runs_cover_both_starts_and_both_variants() -> void:
	var seen := {}
	for r: Array in Play.SALOON_B_RUNS:
		seen["%s %s" % [r[0], r[1]]] = true
	for at in ["door", "table"]:
		for v in ["D", "D+"]:
			check(seen.has("%s %s" % [at, v]), "a run in at the %s with %s" % [at, v])


## The gate's scale is the machine's yardstick (#1867): its script compiles (the nightly runs it before
## each fight, run.py --yardstick) and the gate has the workspace's reading to measure against.
func test_the_gates_yardstick_is_there() -> void:
	var s := load("res://experiments/gunfight_lab/yardstick.gd") as GDScript
	check(s != null and s.can_instantiate(), "yardstick.gd compiles")
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://experiments/gunfight_lab/gate.json"))
	check(float(cfg.get("yardstick_ref_ms", 0.0)) > 0.0, "gate.json has yardstick_ref_ms (%s)" % str(cfg.get("yardstick_ref_ms")))
	check_eq(float(cfg.gate_ms), 43.077, "the gate's own number is unchanged")
	check_eq(int(cfg.need), 9, "and so is how many fights must pass")
