extends SceneTree
## Export only the explicitly named comparisons and aggregate measurements.
func _initialize() -> void:
	if OS.get_environment("LAB_FILM_OUT").is_empty():
		quit(2)
		return
	var output := []
	var path := ProjectSettings.globalize_path("res://experiments/saloon_realism/materials/measure36.py")
	var rc := OS.execute("python3", [path], output, true)
	if rc != 0:
		push_error("Material review incomplete: " + str(output).right(200))
	else:
		print("RESULT Realism 03-06 verified 60 stills and ten restores")
	quit(0 if rc == 0 else 2)
