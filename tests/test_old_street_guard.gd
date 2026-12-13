extends TestCase
## The old test street is retired (#1753; Sean, 2026-12-08: "how do we stop any tests from using it"):
## the game is the valley, and a look judged on scenes/test_street.tscn misleads every decision. This
## guard reads every script, scene, workflow and config in the repo for what loads the old street or
## the old town's layout (OLD below; comment lines aside) and fails on:
##   - any file that does and isn't in config/old_street_callers.json: a new caller (move it to the
##     valley, or a small test room if it only needs a floor and a man);
##   - a listed file that no longer does: take it off the list (the list only shrinks);
##   - any of NEVER doing it at all: the fixed views, goldens, visual checks, scene probe and tour are
##     the valley's for good.
## When the list is empty the scene and the old town's data go (#1753 step 4).

const LIST := "res://config/old_street_callers.json"
## What loads the old street, or the old town (its layout and its scene's node).
const OLD := ["test_street.tscn", "TestStreet", "Waypoints.test_street(", "world=town", "TownLayout.", "config/town.json"]
## Where code, scenes, workflows and data live.
const ROOTS := ["res://src", "res://tools", "res://tests", "res://experiments", "res://scenes", "res://config", "res://.github", "res://addons/saltcreek_native/src"]
const KINDS := ["gd", "py", "sh", "yml", "yaml", "tscn", "tres", "json"]
## Never skipped as a whole folder but these: the labs' kept results (records, not loaders) and builds.
const SKIP_DIRS := ["results", "build", ".godot", "target"]
## The look's judges: never on the old street again.
const NEVER := ["tools/screenshots.gd", "tools/golden_check.py", "tools/visual_checks.py", "tools/scene_probe.gd",
		"tools/tour.gd", ".github/workflows/visual.yml", ".github/workflows/tour.yml", "tools/judge.py", "tools/critic.py"]


func _files(dir: String, out: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.include_hidden = true
	for sub in d.get_directories():
		if not sub in SKIP_DIRS:
			_files(dir.path_join(sub), out)
	for f in d.get_files():
		if f.get_extension() in KINDS:
			out.append(dir.path_join(f))


## The files that name the old street or town outside a comment line (repo paths, no res://).
static func callers_now(files: Array) -> PackedStringArray:
	var found := PackedStringArray()
	for path: String in files:
		var rel := path.trim_prefix("res://")
		if rel == "tests/test_old_street_guard.gd" or rel == LIST.trim_prefix("res://"):
			continue
		var text := FileAccess.get_file_as_string(path)
		if not OLD.any(func(o: String) -> bool: return text.contains(o)):
			continue
		for line in text.split("\n"):
			var s := line.strip_edges()
			if s.begins_with("#") or s.begins_with("\"_doc\""):
				continue
			if OLD.any(func(o: String) -> bool: return s.contains(o)):
				found.append(rel)
				break
	return found


func test_no_new_caller_of_the_old_street() -> void:
	var files: Array = []
	for r: String in ROOTS:
		_files(r, files)
	check(files.size() > 500, "the guard reads the repo (%d files)" % files.size())
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	check(data is Dictionary and (data as Dictionary).has("callers"), "config/old_street_callers.json reads")
	if not data is Dictionary:
		return
	var listed: Dictionary = data.callers
	var now := callers_now(files)
	for rel in now:
		check(listed.has(rel), "%s loads the old test street or the old town (#1753): move it to the valley (or a test room), don't add it to the list" % rel)
	for rel: String in listed:
		check(rel in now, "%s no longer loads the old street: take it off config/old_street_callers.json" % rel)
	for rel: String in NEVER:
		check(not rel in now, "%s is one of the look's judges: never on the old street (#1753)" % rel)
		check(not listed.has(rel), "%s can't be on the old street's list" % rel)


## Films for Sean only in the valley (#1882; Sean, 2026-12-12: the gun-carry film went out on the old map).
## tools/film_world.py is the rule; the film tools ask it before they start a game or pay for a pod.
func _film_world(args: Array) -> Dictionary:
	var out: Array = []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://tools/film_world.py")] + args, out, true)
	var text := String(out[0]) if not out.is_empty() else ""
	var d: Variant = JSON.parse_string(text.strip_edges().split("\n")[-1]) if text != "" else null
	return {"code": code, "data": d, "text": text}


func test_the_film_tools_ask_film_world() -> void:
	for rel: String in ["tools/gpu_render.py", "tools/lab_film.py"]:
		var text := FileAccess.get_file_as_string("res://" + rel)
		check(text.contains("import film_world") and text.contains("film_world.check") and text.contains("film_world.refuse"),
				"%s checks a film's world before it starts (tools/film_world.py)" % rel)


func test_a_film_off_the_valley_is_refused() -> void:
	var dir := OS.get_user_data_dir().path_join("film_world_test")
	DirAccess.make_dir_recursive_absolute(dir)
	var cases := {
		"town": ["@start --size=1280x720 --movie=$OUT/f/f.png", "kick", "@stop", "@encode $OUT/f $OUT/a.mp4 30"],
		"lab": ["@start --movie=$OUT/f/f.png --game-args=--world=valley", "train_lab", "@stop", "@encode $OUT/f $OUT/a.mp4 30"],
		"labscript": ["@godot --path . -s res://experiments/building_lab/saloon_b/break_film.gd -- --out=$OUT", "@encode $OUT/f $OUT/a.mp4 30"],
		"valley": ["@start --movie=$OUT/f/f.png --game-args=--world=valley,--mission=no_justice_cabin", "kick", "@stop", "@encode $OUT/f $OUT/a.mp4 30"],
		"bare": ["# film: valley", "goto 1 2 3", "kick"],
	}
	for name: String in cases:
		var p := dir.path_join(name + ".txt")
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string("\n".join(cases[name]) + "\n")
		f.close()
		var r := _film_world(["check", p])
		check(r.code >= 0, "python3 runs tools/film_world.py (%s)" % r.text)
		var ok: bool = r.data is Dictionary and bool(r.data.get("ok", false))
		check(ok == (name in ["valley", "bare"]), "%s: %s" % [name, r.text.strip_edges()])
	# A bare command file filmed in the town is refused too.
	var r2 := _film_world(["check", dir.path_join("bare.txt"), "--game-args=--world=town"])
	check(r2.data is Dictionary and not bool(r2.data.get("ok", true)), "a command file filmed on the old town: refused (%s)" % r2.text.strip_edges())


func test_every_lab_film_is_the_valleys_or_on_the_list() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	var listed: Dictionary = (data as Dictionary).get("films", {}) if data is Dictionary else {}
	var r := _film_world(["films"])
	check(r.data is Dictionary, "tools/film_world.py films answers (%s)" % r.text.left(200))
	if not r.data is Dictionary:
		return
	for rel: String in r.data:
		var why: Array = r.data[rel]
		if why.is_empty():
			check(not listed.has(rel), "%s is filmed in the valley now: take it off old_street_callers.json's films" % rel)
		else:
			check(listed.has(rel), "%s can't be filmed (%s): film it in the valley (Sean, 2026-12-12), don't add it to the list" % [rel, why])
	for rel: String in listed:
		if rel != "_doc":
			check((r.data as Dictionary).has(rel), "%s on the films list is gone: take it off" % rel)
