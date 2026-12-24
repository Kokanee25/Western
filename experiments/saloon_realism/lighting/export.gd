extends SceneTree
## The pod has Python and Pillow. Only approved stills and numeric summaries leave the game folder.
func _initialize() -> void:
	if OS.get_environment("LAB_FILM_OUT").is_empty():
		quit(2)
		return
	var output := []
	var script := ProjectSettings.globalize_path("res://experiments/saloon_realism/lighting/measure.py")
	var status := OS.execute("python3", [script], output, true)
	if status != 0:
		push_error("Lighting review incomplete: " + str(output).right(240))
	else:
		print("RESULT Realism 02 stills and pan measurements verified")
	quit(0 if status == 0 else 2)
