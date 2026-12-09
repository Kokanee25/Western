extends SceneTree
## Every cleaned clip in a folder baked for each body build (#1697; docs/MOCAP.md "Builds";
## tools/mocap/mocap_build.gd): `<name>@<build>.json` written beside `<name>.json` (the average build
## plays the clean take itself), and one line a clip and build: the cleanup's numbers on the baked
## clip (slide, under the floor, off balance) and its gait (stance width, double support, step, sway).
##   godot --headless -s res://tools/mocap/bake_builds.gd -- --in=DIR [--out=DIR] [--report=FILE]
##       [--notes=FILE] [--only=a,b] [--builds=thin,heavy] [--model=private/<build>_lod1|shared]
## Exit 1 when a baked clip slides over 5 cm, sinks over 1 cm, is off balance longer than its clean take
## or stands on tiptoe where the capture doesn't (#1728: a stance whose sole never comes flat; a foot
## truly on its toes is named in notes.json, "tiptoe").

const MocapBuild := preload("res://tools/mocap/mocap_build.gd")
const MocapClean := preload("res://tools/mocap/mocap_clean.gd")


func _initialize() -> void:
	var src := ""
	var dst := ""
	var report_path := ""
	var notes := {}
	var only := []
	var want := []
	var model: String = load("res://tools/mocap/clean_clips.gd").default_model()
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
		elif a.begins_with("--builds="):
			want = Array(a.substr(9).split(","))
		elif a.begins_with("--model="):
			model = a.substr(8) if a.substr(8) != "shared" else ""
	if src == "":
		printerr("bake_builds: --in=DIR")
		quit(1)
		return
	if dst == "":
		dst = src
	DirAccess.make_dir_recursive_absolute(dst)
	var files := Array(DirAccess.get_files_at(src)).filter(func(f: String) -> bool:
		return f.ends_with(".json") and not "@" in f and not f in ["report.json", "notes.json", "builds.json"])
	files.sort()
	var report := {}
	var bad := 0
	for f: String in files:
		var name := f.get_basename()
		if not only.is_empty() and not name in only:
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(src.path_join(f)))
		if not d is Dictionary or not (d as Dictionary).has("frames"):
			continue
		var opts: Dictionary = notes.get(name, {})
		var mb = MocapBuild.new(StringName(model), opts.get("dials", {}))
		var c0: Dictionary = mb.mc.read(d)
		var g0: Dictionary = mb.gait(c0)
		var base: Dictionary = mb.mc.measure(c0, mb.mc.contacts(c0, mb.mc.poses(c0)))
		report[name] = {mb.average(): {"gait": g0}}
		print("%s %-8s stance %.3f m, double support %.2f, step %.3f m, sway %.3f m, %.2f s; slide %.3f m, under floor %.3f m, off balance %d" % [name, mb.average(),
			g0.stance_width_m, g0.double_support, g0.step_m, g0.sway_m, g0.length_s,
			base.slide_m, base.under_floor_m, base.off_balance_frames])
		for b: String in mb.builds():
			if b == mb.average() or (not want.is_empty() and not b in want):
				continue
			var res: Dictionary = mb.bake(d, b, opts)
			var g: Dictionary = res.gait
			var af: Dictionary = res.report.get("after", {})
			var clip: Dictionary = res.clip
			clip["cleaned"] = {"by": "tools/mocap/mocap_build.gd", "build": b, "done": res.report.get("done", {})}
			var fo := FileAccess.open(dst.path_join("%s@%s.json" % [name, b]), FileAccess.WRITE)
			fo.store_string(JSON.stringify(clip, "", false))
			fo.close()
			report[name][b] = {"gait": g, "after": af}
			report[name][mb.average()]["after"] = base
			var toes: int = MocapClean.tiptoe_runs(af, opts)
			print("%s %-8s stance %.3f m, double support %.2f, step %.3f m, sway %.3f m, %.2f s; slide %.3f m, under floor %.3f m, off balance %d (clean %d); heels down %d of %d stances%s" % [
				name, b, g.stance_width_m, g.double_support, g.step_m, g.sway_m, g.length_s,
				af.get("slide_m", 0.0), af.get("under_floor_m", 0.0), af.get("off_balance_frames", 0), base.get("off_balance_frames", 0),
				int(af.get("stance_runs", 0)) - toes, af.get("stance_runs", 0), "" if toes == 0 else " ON TIPTOE"])
			if af.get("slide_m", 0.0) > 0.05 or af.get("under_floor_m", 0.0) > 0.01 or toes > 0 \
					or int(af.get("off_balance_frames", 0)) > int(base.get("off_balance_frames", 0)):
				bad += 1
	if report_path != "":
		DirAccess.make_dir_recursive_absolute(report_path.get_base_dir())
		var fr := FileAccess.open(report_path, FileAccess.WRITE)
		fr.store_string(JSON.stringify(report, " ", true))
		fr.close()
	quit(1 if bad > 0 else 0)
