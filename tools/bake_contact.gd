extends SceneTree
## Bakes the Colt's contact grid (ContactGrid: the steel the loading hands' fingers close onto, #1466)
## into assets/weapons/colt_saa_contact.bin. Run after the gun's mesh changes (the reload hands' test
## fails when the bake no longer matches):
##   godot --headless -s res://tools/bake_contact.gd
## Untyped where it touches game classes (a -s script compiles before the autoloads).


func _initialize() -> void:
	var m = load("res://src/weapons/colt_model.gd").new()
	m.held = true
	root.add_child(m)
	await process_frame
	var grid = load("res://src/weapons/contact_grid.gd").build(m, ["HeldRound", "LoadPivot"])
	var path: String = load("res://src/weapons/contact_grid.gd").baked_path("colt_saa")
	var err = grid.save(path)
	print("bake_contact: %d cells -> %s (%s)" % [grid.size(), path, error_string(err)])
	quit(0 if err == OK else 1)
