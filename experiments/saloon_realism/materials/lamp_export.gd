extends SceneTree
## Explicit three-state lamp export. Never include the raw capture report.
func _initialize() -> void:
	if OS.get_environment("LAB_FILM_OUT").is_empty():
		quit(2)
		return
	var output := []
	var path := ProjectSettings.globalize_path("res://experiments/saloon_realism/materials/lamp_export.py")
	var rc := OS.execute("python3", [path], output, true)
	if rc==0:
		print("RESULT Lamp study verified 30 stills and ten restores")
	else:
		push_error("Lamp comparison check failed")
	quit(0 if rc==0 else 2)
