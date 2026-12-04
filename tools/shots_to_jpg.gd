extends SceneTree
## Every PNG under a folder made a JPEG beside it (quality 92) and the PNG removed (#928): the GPU
## runner (tools/gpu_render.py collect) shrinks PNGs to 960 wide but keeps JPEGs whole, and the
## materials judge cuts its crops from the 1920 x 1080 review frames.
##
##   godot --headless -s res://tools/shots_to_jpg.gd -- --dir=DIR


func _init() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			dir = a.substr(6)
	if dir == "":
		printerr("shots_to_jpg: --dir=DIR")
		quit(1)
		return
	var n := _walk(dir)
	print("RESULT shots_to_jpg: %d PNGs made JPEGs under %s" % [n, dir])
	quit(0)


func _walk(dir: String) -> int:
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() != "png":
			continue
		var p := dir.path_join(f)
		var img := Image.load_from_file(p)
		if img == null or img.is_empty():
			continue
		img.convert(Image.FORMAT_RGB8)
		if img.save_jpg(p.get_basename() + ".jpg", 0.92) == OK:
			DirAccess.remove_absolute(p)
			n += 1
	for d in DirAccess.get_directories_at(dir):
		n += _walk(dir.path_join(d))
	return n
