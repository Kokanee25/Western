extends SceneTree
## The continuity soak (#2078): `godot --headless --fixed-fps 60 -s res://tools/continuity_soak.gd -- --seed=N --out=DIR`.
## The run is tools/continuity_run.gd, a node loaded here (a -s script can't name the game's autoloads).


func _initialize() -> void:
	var run: Variant = load("res://tools/continuity_run.gd")
	if not run is GDScript or not (run as GDScript).can_instantiate():
		printerr("continuity: tools/continuity_run.gd doesn't load")
		quit(1)  # (never sit there: the nightly would wait out its timeout)
		return
	root.add_child.call_deferred((run as GDScript).new())
