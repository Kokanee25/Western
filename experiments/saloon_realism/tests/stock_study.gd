extends "res://experiments/saloon_realism/tests/bar_study.gd"
## Local continuation of the bar study, starting with the rebuilt counter.
const Dressing := preload("res://experiments/saloon_realism/variant/shelf_dressing.gd")
var dressing := Dressing.new()


func _install_bar(plan: Dictionary) -> void:
	super._install_bar(plan)
	dressing.prepare(bottles_new)
	dressing.apply(true)
	print("STOCK layout ",dressing.report())
	dressing.apply(false)
	_switch("new")
	_switch("old")
