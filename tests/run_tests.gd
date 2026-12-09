extends SceneTree
## Headless test runner: loads every tests/test_*.gd, runs its test_* methods, and exits with
## status 1 if any check fails or any script error is logged while a test runs.
##   godot --headless --fixed-fps 60 -s res://tests/run_tests.gd [-- --only=<file or method>[,<another>...]]
##       [--shard=K/N] [--files=test_a.gd,test_b.gd]
## `--files=` (#1234) runs only those files (whole names; CI's pull requests pass
## tools/test_select.py's choice), before any `--shard` splits them.
## `--shard=K/N` (#1015) runs only the K-th of N shares of the files (CI's parallel test jobs),
## split by config/test_times.json's seconds per file: longest first, each to the lightest share.
## A file not in the table counts as 30 s; refresh it with tools/test_times.py from CI's logs.
## `--shuffle=SEED` (#1326) runs the files (after any shard's split) in an order shuffled by SEED
## (`--shuffle=random` picks one and prints it), so a test that only passes after another shows up by
## name; main's nightly runs it. Rerun the same order with the seed it printed.
## `--order=test_a.gd,test_b.gd` (#1412) runs exactly those files in that order (a CI shard's, replayed:
## tools/run_shard.py). `--list` prints the files a run would take (after --files, --shard, --shuffle) as
## one `files: a,b,c` line and quits. Every run prints that line first, so a CI log says its order.
## `--repeat=N` (#1595) runs each chosen test N times over in this one process (a flake's odds).
## The physics repeats run to run only on one worker thread (#1595): Jolt steps the same with its
## pool at any size, but reports each body's contacts (and which it keeps past
## max_contacts_reported) in the order its threads found them, so a wreck read through them goes
## differently run to run. CI's test jobs run so (an override.cfg, .github/workflows/build.yml);
## the runner's first line says which you have. To replay CI here, write the same file first:
##   printf '[threading]\nworker_pool/max_threads=1\n' > override.cfg   (and remove it after:
## the game you start from this folder would have it too).
## After every file the runner checks what it left behind (tests/leak_check.gd, #1326): nodes in the
## tree, physics bodies, autoload signals, class statics, the engine's dials, tweens. A file that
## leaks fails, naming what, and what it left is taken away before the next file. Files in
## config/test_leaks.json's "known" print their leaks without failing (a ratchet: fix one, take it
## off; a known file that comes up clean says so). `--leaks=off` skips the check.


class ErrorCatcher:
	extends Logger
	var errors: PackedStringArray = []
	var _mutex := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		if swapping and function == "scenario_remove_viewport_visibility_mask":
			return
		_mutex.lock()
		errors.append("%s (%s:%d in %s)" % [rationale if rationale != "" else code, file, line, function])
		_mutex.unlock()

	## While the runner swaps the root's world (`_fresh_world`): the dummy renderer's null scenario, which the
	## viewport tells it to forget, isn't the test's error.
	var swapping := false

	func take() -> PackedStringArray:
		_mutex.lock()
		var out := errors
		errors = PackedStringArray()
		_mutex.unlock()
		return out


var _catcher := ErrorCatcher.new()
var _settings_at_start := {}
const LEAKS_PATH := "res://config/test_leaks.json"


func _initialize() -> void:
	# The private cast (config/private_cast.json, #1282) only in the game: tests make their men as they say,
	# whether or not a session has the private man laid in (test_people_lod checks the cast itself).
	PeopleBodies.cast_suspended = true
	Engine.set_meta(&"town_seed", 0)  # the town's run seed fixed (ValleyFolk.run_seed, #1167): the same town every run
	OS.add_logger(_catcher)
	# Budgets by count, not the clock: a test's world doesn't depend on how busy the machine is.
	World.deterministic = true
	_run.call_deferred()


## A fresh physics world (#1735): each file starts in one, and each test in one when its file keeps nothing
## in 3D between its tests (a file whose `before_all` builds the valley keeps its world for its tests). Jolt
## orders its contacts by its bodies' ids, and in one space those follow every body made there before: one
## more body anywhere, another file's or another test's, decided whether a coach telescoped into an engine
## (the engine's set-down) and whether the hotel's blown bays fell or wedged at the gallery (17 pieces against
## 46). A new World3D is a new Jolt system, its ids from the start, so a test's outcome is its own.
func _fresh_world() -> void:
	_catcher.swapping = true
	root.world_3d = World3D.new()
	_catcher.swapping = false


static func _holds_3d(n: Node) -> bool:
	for c in n.get_children():
		if c is Node3D or _holds_3d(c):
			return true
	return false


## `--only=` takes one name or several with commas between (files by a part of their name, or
## methods by their whole name): the files still run in the suite's order.
static func _wanted(only: String, file: String, method: String) -> bool:
	if only == "":
		return true
	for o: String in only.split(",", false):
		if file.contains(o) or method == o:
			return true
	return false


const TIMES_PATH := "res://config/test_times.json"
const MISSING_SECONDS := 30.0


## The files of shard `k` (0-based) of `n`: every file goes to exactly one shard. Longest first
## (by `times`, seconds per file; a missing file weighs MISSING_SECONDS), each to the shard with
## the least so far, the lowest number on a tie; ties in weight go by name. Deterministic, so
## every CI job computes the same split. tools/test_times.py --check does the same in Python.
static func shard_files(files: Array, times: Dictionary, k: int, n: int) -> Array:
	var weight := func(f: String) -> float: return float(times.get(f, MISSING_SECONDS))
	var order := files.duplicate()
	order.sort_custom(func(a: String, b: String) -> bool:
		var wa: float = weight.call(a)
		var wb: float = weight.call(b)
		return wa > wb if wa != wb else a < b)
	var loads: Array[float] = []
	loads.resize(n)
	loads.fill(0.0)
	var mine: Array = []
	for f: String in order:
		var best := 0
		for i in range(1, n):
			if loads[i] < loads[best]:
				best = i
		loads[best] += weight.call(f)
		if best == k:
			mine.append(f)
	mine.sort()
	return mine


## The suite's files that `--files=` names (whole names, commas between), in the suite's order. A
## name that isn't a test file is an error, not a quiet skip: a renamed test must not drop out of CI.
static func pick_files(files: Array, chosen: String) -> Array:
	var want := {}
	for name: String in chosen.split(",", false):
		want[name.strip_edges()] = true
	for name: String in want:
		if not files.has(name):
			push_error("--files: no test file %s" % name)
	return files.filter(func(f: String) -> bool: return want.has(f))


## The files `--order=` names (whole names, commas between), in its order: a CI shard's own, replayed.
## A name that isn't a test file is an error, as with `--files=`.
static func order_files(files: Array, given: String) -> Array:
	var out := []
	for name: String in given.split(",", false):
		var f := name.strip_edges()
		if not files.has(f):
			push_error("--order: no test file %s" % f)
		elif not out.has(f):
			out.append(f)
	return out


## `files` in an order shuffled by `seed_n` (the same seed, the same order, on any machine).
static func shuffled(files: Array, seed_n: int) -> Array:
	var out := files.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out


## config/test_leaks.json's "known": file -> why (files whose leaks print but don't fail yet).
static func load_known_leaks() -> Dictionary:
	var text := FileAccess.get_file_as_string(LEAKS_PATH)
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	return parsed.get("known", {}) if parsed is Dictionary else {}


static func load_times() -> Dictionary:
	var text := FileAccess.get_file_as_string(TIMES_PATH)
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	return parsed if parsed is Dictionary else {}


## Each file starts as the game does (#1015): GameReset.clear_statics (the props' per-id counters,
## so each prop's id, variant and seed; the lamp list, blood, smoke, the story), every setting as the
## suite started (twenty test files set library_motion, real_look, people_threads and the like, not all
## of them back) and the engine's physics catch-up as the project has it (the dev bridge raises it).
## So a file's world is the same whichever files ran before it: alone, in its CI shard or in the
## whole suite. GameReset is loaded once the autoloads are up: named here, the runner's own
## compile would pull in scripts that use Events and Settings before they exist.
func _fresh_start() -> void:
	(load("res://src/main/game_reset.gd") as GDScript).call(&"clear_statics")
	var settings := root.get_node_or_null(^"Settings")
	if settings:
		var put_back := false
		for key: String in _settings_at_start:
			if settings.get(key) != _settings_at_start[key]:
				settings.set(key, _settings_at_start[key])
				put_back = true
		# (set straight, a setting doesn't reach what it drives: the look's statics follow it again, #1326)
		if put_back and settings.has_method(&"_apply_quantise"):
			settings.call(&"_apply_quantise")
	Engine.max_physics_steps_per_frame = ProjectSettings.get_setting(
			"physics/common/max_physics_steps_per_frame", 8)


func _run() -> void:
	var only := ""
	var shard := ""
	var chosen := ""
	var shuffle := ""
	var leak_check := true
	var repeat := 1
	var order := ""
	var list_only := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.substr(7)
		elif arg.begins_with("--shuffle="):
			shuffle = arg.substr(10)
		elif arg.begins_with("--repeat="):
			repeat = maxi(int(arg.substr(9)), 1)
		elif arg == "--leaks=off":
			leak_check = false
		elif arg.begins_with("--files="):
			chosen = arg.substr(8)
		elif arg.begins_with("--order="):
			order = arg.substr(8)
		elif arg == "--list":
			list_only = true
		elif arg.begins_with("--shard="):
			shard = arg.substr(8)
	var settings := root.get_node_or_null(^"Settings")
	if settings:
		settings.autosave = false
		settings.reset_to_defaults()
		# Every setting as the suite starts (reset_to_defaults leaves some, e.g. library_motion,
		# people_threads, room_light, as they are), put back before each file.
		for prop: Dictionary in settings.get_property_list():
			if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				var v: Variant = settings.get(prop.name)
				_settings_at_start[prop.name] = v.duplicate(true) if v is Array or v is Dictionary else v

	var threads := int(ProjectSettings.get_setting("threading/worker_pool/max_threads", -1))
	print("worker threads: %s" % ("1, as CI: the physics repeats run to run" if threads == 1 else
			"%s (CI runs 1: here a wreck can go differently run to run; tests/run_tests.gd's head says how to match it)" % ("the machine's" if threads < 1 else str(threads))))
	var files := Array(DirAccess.get_files_at("res://tests")).filter(
			func(f: String) -> bool: return f.begins_with("test_") and f.ends_with(".gd") and f != "test_case.gd")
	files.sort()
	var failed: PackedStringArray = []
	_catcher.take()
	if order != "":
		files = order_files(files, order)
	elif chosen != "":
		files = pick_files(files, chosen)
		print("files: %d chosen (--files)" % files.size())
	# (a --files or --order name that isn't a test file fails the run: #1582 item 8)
	for e in _catcher.take():
		failed.append("run: %s" % e)
	if shard != "":
		var parts := shard.split("/")
		var k := int(parts[0]) if parts.size() == 2 else 0
		var n := int(parts[1]) if parts.size() == 2 else 0
		if n < 1 or k < 1 or k > n:
			push_error("--shard wants K/N with 1 <= K <= N, got %s" % shard)
			quit(1)
			return
		var times := load_times()
		files = shard_files(files, times, k - 1, n)
		var expect := 0.0
		for f: String in files:
			expect += float(times.get(f, MISSING_SECONDS))
		print("shard %d/%d: %d files, ~%.0f s by %s" % [k, n, files.size(), expect, TIMES_PATH])
	if shuffle != "":
		var seed_n := randi() % 1000000 if shuffle == "random" else int(shuffle)
		files = shuffled(files, seed_n)
		print("order: shuffled by seed %d (rerun it: --shuffle=%d)" % [seed_n, seed_n])
	print("files: %s" % ",".join(files))
	if list_only:
		OS.remove_logger(_catcher)
		quit(1 if failed.size() > 0 else 0)
		return
	var leaks: RefCounted = (load("res://tests/leak_check.gd") as GDScript).new() if leak_check else null
	var known := load_known_leaks()
	var leaked_files: PackedStringArray = []
	var ran_files := 0
	var passed := 0
	var started := Time.get_ticks_msec()
	for file in files:
		var file_started := Time.get_ticks_msec()
		_fresh_start()
		if leaks:
			leaks.call(&"take", root)  # (no frame waited for: a file starts on the frame it always did)
		var path := "res://tests/%s" % file
		var script := load(path) as GDScript
		if script == null or not script.can_instantiate():
			failed.append("%s: could not load" % file)
			continue
		var methods: Array[String] = []
		for m in script.get_script_method_list():
			var n: String = m.name
			if n.begins_with("test_") and not methods.has(n) and _wanted(only, file, n):
				methods.append(n)
		if methods.is_empty():
			continue
		ran_files += 1
		_fresh_world()
		var case: TestCase = script.new()
		case.name = file.get_basename()
		root.add_child(case)
		var runs: Array[String] = []
		for method in methods:
			for r in repeat:
				runs.append(method)
		for k in runs.size():
			var method := runs[k]
			case.current_test = "%s::%s" % [file.get_basename(), method]
			if repeat > 1:
				case.current_test += " (run %d of %d)" % [k % repeat + 1, repeat]
			case.failures.clear()
			if k > 0 and not _holds_3d(case):
				_fresh_world()
			await case.before_each()
			await case.call(method)
			await case.after_each()
			for e in _catcher.take():
				case.failures.append("%s: script error: %s" % [case.current_test, e])
			if case.failures.is_empty():
				passed += 1
				print("  ok   %s" % case.current_test)
			else:
				for f in case.failures:
					failed.append(f)
					print("  FAIL %s" % f)
		await case.after_all()
		case.queue_free()
		await process_frame
		# (what the file's teardown logged is its own, not the next file's: #1582 item 8)
		for e in _catcher.take():
			failed.append("%s: script error after its tests: %s" % [file, e])
		if leaks:
			# (no frames of its own: what the file queue_freed went at the frame's end, and every later file
			# starts on the frame it always did; a file sensitive to that is #1326's next red)
			# (compared as the next file will find it, its fresh start made: what GameReset clears and the
			# settings the runner puts back aren't this file's leaks, #1412)
			_fresh_start()
			var left: PackedStringArray = leaks.call(&"leaks", root)
			var orphans: int = leaks.call(&"orphans")
			if orphans > 0:
				print("  orphans %s: %d nodes made and neither in the tree nor freed" % [file, orphans])
			leaks.call(&"free_system_nodes", root)
			if not left.is_empty():
				leaked_files.append(file)
				var head := "leaks (known, config/test_leaks.json)" if known.has(file) else "leaks"
				for l in left:
					print("  %s %s: %s" % ["LEAK" if not known.has(file) else "leak", file, l])
				if not known.has(file):
					failed.append("%s: %s: %s" % [file, head, "; ".join(left)])
				leaks.call(&"free_leaks", root)
			elif known.has(file):
				print("  clean %s: listed in config/test_leaks.json but left nothing behind (take it off)" % file)
			for e in _catcher.take():
				failed.append("%s: script error as it was cleared away: %s" % [file, e])
		# Read by tools/test_times.py to refresh config/test_times.json (#1015).
		print("  time %s %.1fs" % [file, (Time.get_ticks_msec() - file_started) / 1000.0])

	_fresh_start()  # (what the statics hold goes before the engine's own teardown)
	await process_frame
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	print("\n%d passed, %d failed (%.1fs)" % [passed, failed.size(), seconds])
	if leaks:
		print("leaks: %d of %d files left something behind%s" % [leaked_files.size(), ran_files,
				(": " + " ".join(leaked_files)) if not leaked_files.is_empty() else ""])
	for f in failed:
		print("  - %s" % f)
	await _quit_as_the_game_does()
	OS.remove_logger(_catcher)
	quit(1 if failed.size() > 0 else 0)


## What GameQuit.quit does before the tree quits, but its watchdog (#435): our worker tasks waited
## for (at most 2 s), the sound warm-up finished, and the black box closed (a no-op under -s).
## Without it, #1015's shards 2, 4 and 6 crashed in the engine's cleanup after every test passed
## (SIGABRT from a segfault on a null mutex); the whole suite in one run didn't.
func _quit_as_the_game_does() -> void:
	var game_quit := load("res://src/main/game_quit.gd") as GDScript
	var t0 := Time.get_ticks_msec()
	while not (game_quit.call(&"in_flight", self) as PackedStringArray).is_empty() and Time.get_ticks_msec() - t0 < 2000:
		await process_frame
	(load("res://src/audio/synth_sounds.gd") as GDScript).call(&"finish_warm")
	(load("res://src/debug/crash_reports.gd") as GDScript).call(&"clean_quit")
