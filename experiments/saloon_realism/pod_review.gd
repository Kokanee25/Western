extends SceneTree
## @godot entry point for the existing runner. Only export measured, allowlisted results.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or args[0] not in ["first-with-tours", "full", "walk-with-clips"] or OS.get_environment("LAB_FILM_OUT").is_empty():
		quit(2)
		return
	var output := []
	var script := ProjectSettings.globalize_path("res://experiments/saloon_realism/pod_review.py")
	var status := OS.execute("python3", [script, args[0]], output, true)
	if status != 0:
		push_error("Review failed for " + args[0] + ": " + str(output).right(160))
	else:
		print("RESULT Realism 01 ", args[0], " verified and exported")
	quit(0 if status == 0 else 2)
