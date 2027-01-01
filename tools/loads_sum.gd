extends SceneTree
## Each building's loads to the last digit (#2209): every spec in config/buildings built on its own,
## analysed from the top, rested (MemberRows), then a member of each of several kinds broken in it while
## it rests, the settle's update after each. A line each: the sum and a hash of `load`, `utilisation`,
## `critical_t` and `mode`, the ground's load, what's falling, and how many members the settle made. Run
## on main and on a branch and compare the two files (the time and the members made aside): a change to
## what the analysis reads must leave every other number as it was. A building a run (`--only`): how many
## of a building's members can rest depends a little on what was built before it in the same game.
## `--only=wall_panel`: the masonry wall, laid from three seeds (#2330: its analysis is the core's too).
##
##   godot --headless --fixed-fps 60 -s res://tools/loads_sum.gd -- [--only=barber,hotel] [--out=build/loads_sum.txt]
##   for b in config/buildings/*.json; do n=$(basename $b .json); godot --headless --fixed-fps 60 \
##       -s res://tools/loads_sum.gd -- --only=$n --out=build/loads_sum/$n.txt; done

const LIB := "res://tools/loads_sum_lib.gd"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only: PackedStringArray = []
	var path := "build/loads_sum.txt"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a.begins_with("--out="):
			path = a.trim_prefix("--out=")
	for i in 3:
		await physics_frame  # (the autoloads are in by now)
	var lib: GDScript = load(LIB)
	lib.deterministic()
	var world := Node3D.new()
	root.add_child(world)
	var lines: Array[String] = []
	var specs := Array(DirAccess.get_files_at("res://config/buildings"))
	specs.sort()
	for f: String in specs:
		var spec := f.get_basename()
		if not f.ends_with(".json") or (not only.is_empty() and not spec in only):
			continue
		seed(7)
		var got: Array[String] = await lib.run(world, spec)
		for l in got:
			print(l)
		lines.append_array(got)
		for i in 2:
			await physics_frame
	for piece: String in lib.MASONRY:
		if only.is_empty() or piece in only:
			var got: Array[String] = await lib.run_masonry(world, piece)
			for l in got:
				print(l)
			lines.append_array(got)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string("\n".join(lines) + "\n")
	out.close()
	quit(0)
