extends SceneTree
## The social lab's entry (#1423): `godot --headless -s res://experiments/social_lab/lab_main.gd --
## --seed=N --days=D --out=DIR [--save-check=DAY:STEP] [--proposed=1]`. Writes DIR/seed_N.json (run.py runs the seeds
## and writes the reports). No valley scene: the town's minds only, on tokens (README.md).

## (Loaded at run time, not preloaded: the autoloads (Events) aren't there yet when this script compiles.)
var Run: GDScript


class Catcher:
	extends Logger
	var errors := {}
	var _m := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _bt: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_m.lock()
		var k := "%s (%s:%d in %s)" % [rationale if rationale != "" else code, file.get_file(), line, function]
		errors[k] = int(errors.get(k, 0)) + 1
		_m.unlock()


var _catcher := Catcher.new()


func _initialize() -> void:
	PeopleBodies.cast_suspended = true
	Engine.set_meta(&"town_seed", 0)
	World.deterministic = true
	OS.add_logger(_catcher)
	_go.call_deferred()


func _go() -> void:
	Run = load("res://experiments/social_lab/lab_run.gd")
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			args[a.substr(2, a.find("=") - 2)] = a.substr(a.find("=") + 1)
	var s := int(args.get("seed", "1"))
	var days := int(args.get("days", "10"))
	var out_dir := String(args.get("out", "build/social_lab"))
	DirAccess.make_dir_recursive_absolute(out_dir)
	if String(args.get("proposed", "0")) == "1":
		load("res://experiments/social_lab/lab_town.gd").set("proposed", true)
	var res: Dictionary
	if args.has("save-check"):
		var p := String(args["save-check"]).split(":")
		res = Run.save_check(s, int(p[0]), int(p[1]) if p.size() > 1 else 40, root)
		res["errors"] = _catcher.errors
		_write("%s/save_seed_%d.json" % [out_dir, s], res)
	else:
		res = Run.run(s, days, root)
		res["errors"] = _catcher.errors
		_write("%s/seed_%d.json" % [out_dir, s], res)
	print("social_lab seed %d: %s" % [s, "done" if not res.is_empty() else "nothing"])
	await process_frame
	quit(0)


func _write(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
