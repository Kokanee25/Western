extends SceneTree
## Footfall's run and bake (#1760): the entry. The work is tools/footfall_run.gd (loaded at run time:
## the autoloads, Events among them, aren't there yet when this script compiles). tools/footfall.sh runs it.


func _initialize() -> void:
	PeopleBodies.cast_suspended = true
	Engine.set_meta(&"town_seed", 0)
	World.deterministic = true
	_go.call_deferred()


func _go() -> void:
	var n: Node = (load("res://tools/footfall_run.gd") as GDScript).new()
	n.name = "Footfall"
	root.add_child(n)
	n.call(&"_go")
