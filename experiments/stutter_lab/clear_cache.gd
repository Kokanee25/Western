extends SceneTree
## Clears the game's shader and pipeline caches (user://shader_cache, user://vulkan) for a cold
## start: `godot --headless -s res://experiments/stutter_lab/clear_cache.gd` (the request's first line).


func _init() -> void:
	for dir in ["user://shader_cache", "user://vulkan"]:
		_clear(ProjectSettings.globalize_path(dir))
	print("RESULT caches cleared")
	quit()


func _clear(path: String) -> void:
	for d in DirAccess.get_directories_at(path):
		_clear(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)
