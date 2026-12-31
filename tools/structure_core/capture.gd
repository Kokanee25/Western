extends SceneTree
## The Rust structure core's study (#2321): a building of today's main written out in the format the
## core's importer reads (Kokanee25/SaltCreekEngine, simulation/src/western/import.rs), and what Godot
## does to it in three scenarios, captured for `tools/structure_core/host` to hold the core to:
## six shots, a corner's ground members released, one member broken outright. See README.md here.
##
##   godot --headless --fixed-fps 60 -s res://tools/structure_core/capture.gd -- --only=barber [--out=build/structure_core]
##
## A building a run (as tools/loads_sum.gd: how a building is built depends a little on what was built
## before it in the same game). Writes build/structure_core/<spec>/*.json and start.txt.

const LIB := "res://tools/structure_core/capture_lib.gd"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := "saloon_b"
	var out := "build/structure_core"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	for i in 3:
		await physics_frame  # (the autoloads are in by now)
	var lib: RefCounted = (load(LIB) as GDScript).new()
	var ok: bool = await lib.run(self, only, out.path_join(only))
	quit(0 if ok else 1)
