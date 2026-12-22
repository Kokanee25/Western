extends SceneTree
## #1761: writes the start-up settings a trial run wants to override.cfg (a build machine's, never committed):
##   godot --headless -s res://experiments/godot48/setting.gd -- multi_bounce streaming   (none: takes it away)
func _initialize() -> void:
	var want := OS.get_cmdline_user_args()
	var text := "[rendering]\n"
	if want.has("multi_bounce"):
		text += "lights_and_shadows/multi_bounce_occlusion/enabled=true\n"
	if want.has("streaming"):
		text += "textures/streaming/enabled=true\n"
	if want.is_empty():
		DirAccess.remove_absolute("res://override.cfg")
	else:
		FileAccess.open("res://override.cfg", FileAccess.WRITE).store_string(text)
	print("RESULT override.cfg: ", ", ".join(want))
	quit()
