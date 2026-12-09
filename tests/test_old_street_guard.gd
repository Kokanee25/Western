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
