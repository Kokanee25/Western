extends SceneTree
## The mocap cleanup on a folder of retargeted clips (#1413; docs/MOCAP.md "Cleaning takes"): each
## `<name>.json` in --in cleaned by tools/mocap/mocap_clean.gd and written to --out under the same
## name, with a report of each clip's faults before and after.
##   godot --headless -s res://tools/mocap/clean_clips.gd -- --in=DIR --out=DIR [--report=FILE]
##       [--notes=FILE] [--only=a,b] [--model=private/<build>_lod1|shared]
## --model: the man it's cleaned for (his fitted anatomy); default the private cast's when it's laid in
## (the MetaHuman townsman every man is in debug builds), else the shared anatomy.
## --notes: a take's own options (notes.json beside the takes): {"<name>": {"balance": false,
## "seated": true, "jitter": false, "feet": false, "dials": {...config/mocap_clean.json's groups}}}.
## Exit 1 when a clip couldn't be read or comes out with its feet still sliding or under the floor.

const MocapClean := preload("res://tools/mocap/mocap_clean.gd")


func _initialize() -> void:
	var src := ""
	var dst := ""
	var report_path := ""
	var notes := {}
	var only := []
	var model := default_model()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--in="):
			src = a.substr(5)
		elif a.begins_with("--out="):
			dst = a.substr(6)
		elif a.begins_with("--report="):
			report_path = a.substr(9)
		elif a.begins_with("--notes="):
			var p := a.substr(8)
			if FileAccess.file_exists(p):
				var nd: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
				notes = nd if nd is Dictionary else {}
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a.begins_with("--model="):
			model = a.substr(8) if a.substr(8) != "shared" else ""
	print("cleaning for %s" % (model if model != "" else "the shared anatomy"))
	if src == "" or dst == "":
		printerr("clean_clips: --in=DIR --out=DIR")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(dst)
	var files := Array(DirAccess.get_files_at(src)).filter(func(f: String) -> bool: return f.ends_with(".json") and not f in ["report.json", "notes.json"])
	files.sort()
	var report := {}
	var bad := 0
	for f: String in files:
		var name := f.get_basename()
		if not only.is_empty() and not name in only:
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(src.path_join(f)))
		if not d is Dictionary or not (d as Dictionary).has("frames"):
			printerr("clean_clips: can't read %s" % f)
			bad += 1
			continue
		var opts: Dictionary = notes.get(name, {})
		var mc = MocapClean.new(opts.get("dials", {}), StringName(model))
		var res: Dictionary = mc.clean(d, opts)
		var out: Dictionary = res.clip
		out["cleaned"] = {"by": "tools/mocap/mocap_clean.gd", "done": res.report.get("done", {})}
		var fo := FileAccess.open(dst.path_join(f), FileAccess.WRITE)
		fo.store_string(JSON.stringify(out, "", false))
		fo.close()
		report[name] = res.report
		var b: Dictionary = res.report.get("before", {})
		var af: Dictionary = res.report.get("after", {})
		print("%s: slide %.3f -> %.3f m, under floor %.3f -> %.3f m, jitter %.0f -> %.0f, snap %.1f -> %.1f rad/s, off balance %d -> %d frames" % [
			name, b.get("slide_m", 0.0), af.get("slide_m", 0.0), b.get("under_floor_m", 0.0), af.get("under_floor_m", 0.0),
			b.get("jitter", 0.0), af.get("jitter", 0.0), b.get("snap_rad_s", 0.0), af.get("snap_rad_s", 0.0),
			b.get("off_balance_frames", 0), af.get("off_balance_frames", 0)])
		var toes: int = MocapClean.tiptoe_runs(af, opts)
		print("%s: heels down in %d of %d stances (flattest %.1f deg, worst %.1f)%s" % [name,
			int(af.get("stance_runs", 0)) - toes, af.get("stance_runs", 0), af.get("sole_flattest_deg", 0.0),
			af.get("sole_worst_deg", 0.0), "" if toes == 0 else ": ON TIPTOE (#1728; a foot truly on its toes: \"tiptoe\" in notes.json)"])
		if af.get("slide_m", 0.0) > 0.05 or af.get("under_floor_m", 0.0) > 0.01 or toes > 0:
			bad += 1
	if report_path != "":
		DirAccess.make_dir_recursive_absolute(report_path.get_base_dir())
		var fr := FileAccess.open(report_path, FileAccess.WRITE)
		fr.store_string(JSON.stringify(report, " ", true))
		fr.close()
	quit(1 if bad > 0 else 0)


## The man the game's people are played by (#1683): the private cast's build at its near level when
## it's laid in (config/private_cast.json; debug and local builds), else the shared anatomy ("").
static func default_model() -> String:
	var c: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://config/private_cast.json"))
	if not c is Dictionary or not c.get("on", false):
		return ""
	var m := "private/%s_%s" % [c.get("build", ""), c.get("near", "lod1")]
	return m if FileAccess.file_exists("res://assets/people/%s.json" % m) else ""
