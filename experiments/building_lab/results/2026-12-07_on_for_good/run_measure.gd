extends SceneTree
## Runs measure_node.gd once the autoloads are up (a SceneTree script can't name them).


func _initialize() -> void:
	await process_frame
	root.add_child(load("res://experiments/building_lab/results/2026-12-07_on_for_good/measure_node.gd").new())
