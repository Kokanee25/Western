extends SceneTree
## Measuring only (#2305; removed before the PR merges): puts main's own copy ("before") or this branch's
## ("mine") of every file the front's work changed over the tree, so one pod can measure the two turn about.
##   godot --headless -s res://requests/render/before_2305/swap.gd -- before|mine
func _initialize() -> void:
	var which := "mine"
	for a in OS.get_cmdline_user_args():
		if a == "before" or a == "mine":
			which = a
	var root := "res://requests/render/before_2305/%s" % which
	var n := _copy(root, root)
	print("RESULT swap %s: %d files" % [which, n])
	quit(0 if n > 0 else 1)


func _copy(dir: String, root: String) -> int:
	var n := 0
	for f in DirAccess.get_files_at(dir):
		var from := dir + "/" + f
		# (kept as .txt: a second copy of a script with a class_name must not be one Godot can load)
		var to := "res://" + from.substr(root.length() + 1).trim_suffix(".txt")
		var bytes := FileAccess.get_file_as_bytes(from)
		var out := FileAccess.open(to, FileAccess.WRITE)
		out.store_buffer(bytes)
		out.close()
		n += 1
	for d in DirAccess.get_directories_at(dir):
		n += _copy(dir + "/" + d, root)
	return n
