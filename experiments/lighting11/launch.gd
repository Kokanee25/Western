extends SceneTree
# This coordinator has no viewport. Each measured child renders on Vulkan.
func _initialize() -> void:
	var reply := []
	var script := ProjectSettings.globalize_path("res://experiments/lighting11/benchmark.py")
	var code := OS.execute("python3",[script],reply,true)
	for line in reply:
		print(line)
	quit(0 if code==0 else 1)
