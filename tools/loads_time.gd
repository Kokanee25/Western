extends SceneTree
## How long a building's loads take from the top (#2324): each spec built on its own and analysed from
## the top several times, the best of them, in three parts: the setting-up (what's broken, what falls,
## the order), the members' records handed over, and the sums. With the native solver (LoadCore) and,
## `--script`, with the script's own sums, in one run. One game at a time.
##
## `--fall`: a corner's fall instead (the study's 25 ground members released at once, in the building lab with
## the valley's settle queue): what the queue takes of the main thread over it, a tick, and on its worst tick, and
## what it leaves over its limit or hanging. `--far`: the far corner's 60 (#2326).
##
##   godot --headless --fixed-fps 60 -s res://tools/loads_time.gd -- [--only=saloon_b,hotel,barber] [--runs=5] [--script] [--fall [--far]]

const LIB := "res://tools/loads_time_lib.gd"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only: PackedStringArray = ["saloon_b", "hotel", "barber"]
	var runs := 5
	var script_too := false
	var fall := false
	var far := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a.begins_with("--runs="):
			runs = int(a.trim_prefix("--runs="))
		elif a == "--script":
			script_too = true
		elif a == "--fall":
			fall = true
		elif a == "--far":
			far = true
	for i in 3:
		await physics_frame  # (the autoloads are in by now)
	var lib: GDScript = load(LIB)
	var world := Node3D.new()
	root.add_child(world)
	for spec in only:
		for l: String in (await lib.fall(self, spec, runs, script_too, far) if fall else await lib.run(world, spec, runs, script_too)):
			print(l)
	quit(0)
