extends TestCase
## A render's region of the valley (#1615, ValleyRegion): `--region=<place>[,radius]` builds only what's
## within it (the spec buildings, the railway, the folk's men, the street's dressing); off, the valley's
## whole. The game never sets it.

var holder: Node
var valley: ValleyWorld


func after_each() -> void:
	ValleyRegion.off()
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		await physics_frames(3)
	holder = null


func _load() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)


func test_places_resolve_to_their_buildings() -> void:
	# A lot with a spec: its building's middle (its `at` is the front corner, the building runs back north).
	var u: Variant = ValleyRegion.where("undertaker")
	check(u is Vector2, "the undertaker's lot is a place")
	if u is Vector2:
		check(absf(u.x - 112.13) < 0.5 and absf(u.y + 17.7) < 0.5, "his building's middle (%s)" % u)
	var s: Variant = ValleyRegion.where("saloon")
	check(s is Vector2 and absf(s.x - 14.0) < 0.5 and absf(s.y + 21.0) < 0.5, "saloon B's middle (%s)" % s)
	check(ValleyRegion.where("church") is Vector2, "a valley place")
	check(ValleyRegion.where("12:-30") == Vector2(12, -30), "x:z")
	check(ValleyRegion.where("no_such_place") == null, "an unknown place is none")


func test_the_command_line_sets_and_clears_it() -> void:
	check(not ValleyRegion.on, "off by default")
	check(ValleyRegion.has(Vector2(5000, 5000)), "off, everything is in it")
	check(ValleyRegion.from_args(PackedStringArray(["--region=undertaker,25"])), "set from --region=")
	check(ValleyRegion.on and is_equal_approx(ValleyRegion.radius, 25.0), "on, 25 m")
	check(ValleyRegion.has(Vector2(112.13, -17.7), 0.0) and not ValleyRegion.has(Vector2(14.0, -21.0)), "the undertaker's in it, saloon B isn't")
	check(ValleyRegion.from_args(PackedStringArray(["--region=all"])) and not ValleyRegion.on, "`all` is the whole valley")
	check(not ValleyRegion.from_args(PackedStringArray(["--other"])), "no flag, nothing set")


func test_a_radius_after_a_slash_and_the_men_kept() -> void:
	# (#2163, tools/films/funeral.gd: the dev bridge splits its game args at commas, and a film's moment takes
	# men whose day never comes near its place.)
	check(ValleyRegion.from_args(PackedStringArray(["--region=-100:-195/36", "--region-men=wife+doctor"])), "set from --region=x:z/r")
	check(ValleyRegion.on and is_equal_approx(ValleyRegion.radius, 36.0) and ValleyRegion.centre == Vector2(-100, -195), "36 m round the point")
	check(ValleyRegion.men.has("wife") and ValleyRegion.men.has("doctor") and not ValleyRegion.men.has("barkeep"), "the men named are kept")
	check(not ValleyRegion.all_men, "not every man")
	ValleyRegion.from_args(PackedStringArray(["--region=undertaker", "--region-men=all"]))
	check(ValleyRegion.all_men, "--region-men=all keeps every man")
	ValleyRegion.from_args(PackedStringArray(["--region=undertaker"]))
	check(not ValleyRegion.all_men and ValleyRegion.men.is_empty(), "and a region with no men named keeps none beyond its own")


func test_a_render_tool_picks_the_margin_by_its_cameras() -> void:
	ValleyRegion.for_render("undertaker", [Vector3(5.6, 0.05, 12.3)])
	check(ValleyRegion.on and is_equal_approx(ValleyRegion.radius, ValleyRegion.MARGIN), "every camera inside: the tight margin")
	ValleyRegion.for_render("undertaker", [Vector3(5.6, 0.05, 12.3), Vector3(7.2, 1.7, -17.0)])
	check(is_equal_approx(ValleyRegion.radius, ValleyRegion.OUTSIDE), "one outside: the wider one")


func test_the_undertakers_region_builds_him_and_not_the_far_town() -> void:
	ValleyRegion.set_from("undertaker")
	await _load()
	if ValleyWorld.buildings_default:
		check(valley.buildings.has("undertaker"), "the undertaker's built")
	for far: String in ["saloon", "general_store", "jail", "church"]:
		check(not valley.buildings.has(far), "%s isn't (outside the region)" % far)
	check(valley.railway == null, "the railway's left out (it passes ~45 m north)")
	check(valley.farmhouse == null, "the farmhouse is far off")
	if valley.folk:
		check(valley.folk.data.people.size() < 28, "only the men whose day comes here (%d)" % valley.folk.data.people.size())
		var ids: Array = valley.folk.data.people.map(func(p: Dictionary) -> String: return String(p.id))
		check(ids.has("undertaker"), "the undertaker himself is among them")


func test_off_the_whole_valley_is_built() -> void:
	await _load()
	if ValleyWorld.buildings_default:
		for b: String in ["undertaker", "saloon", "jail", "church"]:
			check(valley.buildings.has(b), "%s built" % b)
	if ValleyWorld.railway_default:
		check(valley.railway != null, "the railway built")
