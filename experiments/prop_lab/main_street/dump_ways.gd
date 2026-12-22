extends SceneTree
## #2150: the ways Main Street's dressing keeps clear of (ValleyStreetDressing._segments, its town links, the
## folk's spots and RideThere's stands) and what it put down, as JSON for planning placements offline.
##   godot --headless -s res://experiments/prop_lab/main_street/dump_ways.gd -- --out=FILE

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "build/main_street_ways.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var holder := Node.new()
	root.add_child(holder)
	var valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	for i in 3:
		await physics_frame
	var d = valley.get(&"street_dress")
	var segs := []
	for s: Array in d.get(&"_segments"):
		segs.append([s[0].x, s[0].y, s[1].x, s[1].y])
	var placed := []
	for p: Array in d.get(&"_placed"):
		var c := []
		for v: Vector2 in p[0]:
			c.append([v.x, v.y])
		placed.append(c)
	# What went loose as it settled (test_valley_street_dressing's rest check), by name and place.
	for i in 30:
		await physics_frame
	var loose := []
	for m: Dictionary in d.made:
		var p = m.node
		if is_instance_valid(p) and p.get(&"loose") == true:
			loose.append("%s at %s" % [m.what, m.at])
	print("loose: %s" % [loose])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"segments": segs, "placed": placed, "skipped": d.skipped, "loose": loose}))
	print("wrote %s: %d segments" % [out, segs.size()])
	quit()
