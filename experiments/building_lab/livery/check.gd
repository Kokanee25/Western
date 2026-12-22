extends SceneTree
## The livery's layouts, built and measured headless (check_run.gd; a -s script compiles before the autoloads):
##   godot --headless --fixed-fps 60 -s res://experiments/building_lab/livery/check.gd -- [--only=livery_a] [--out=build/livery]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	root.add_child(load("res://experiments/building_lab/livery/check_run.gd").new())
