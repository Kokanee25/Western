extends SceneTree
## Authorize the named comparisons only after verifying all ten sequences.
func _initialize() -> void:
	if OS.get_environment("LAB_FILM_OUT").is_empty():
		quit(2)
		return
	var path := ProjectSettings.globalize_path("res://experiments/saloon_realism/passes/measure.py")
	var rc := OS.execute("python3", [path], [], true)
	if rc == 0:
		print("RESULT Realism 07-09 verified 50 stills and ten restores")
	else:
		push_error("Realism 07-09 comparison checks failed")
	quit(0 if rc == 0 else 2)
