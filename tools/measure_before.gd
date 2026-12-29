extends SceneTree
## MEASURING ONLY (#2301), removed before the PR: runs measure_before.py (the pod's jobs run Godot only).
func _init() -> void:
	var out := []
	var rc := OS.execute("python3", ["tools/measure_before.py", OS.get_cmdline_user_args()[0]], out, true)
	print("\n".join(out), " rc ", rc)
	quit(rc)
