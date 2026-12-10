extends TestCase
## No stutter (#1624): every effect the game makes in play is drawn by the load's warm-up
## (ShaderWarmup), so its shaders and pipelines are compiled before play. A new effect that isn't
## listed fails here: add it to ShaderWarmup (drawn by its own code) and to EFFECT_SOURCES.


## Every script under src/ that makes particles or fog is in ShaderWarmup.EFFECT_SOURCES.
func test_every_effect_maker_is_warmed() -> void:
	var stack: Array[String] = ["res://src"]
	var found := 0
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for d in DirAccess.get_directories_at(dir):
			stack.append(dir.path_join(d))
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var path := dir.path_join(f)
			if path == "res://src/main/shader_warmup.gd":
				continue
			var text := FileAccess.get_file_as_string(path)
			for maker: String in ShaderWarmup.EFFECT_MAKERS:
				if maker in text:
					found += 1
					check(ShaderWarmup.EFFECT_SOURCES.has(path),
							"%s makes %s in play but ShaderWarmup doesn't warm it: draw it there and list it in EFFECT_SOURCES" % [path, maker])
					break
	check(found >= 10, "the scan found the effects (%d scripts)" % found)
	for path: String in ShaderWarmup.EFFECT_SOURCES:
		check(ResourceLoader.exists(path), "EFFECT_SOURCES names %s, which is gone" % path)


## Every shader file is drawn but the few skipped (each with its reason), and the skipped exist.
func test_every_shader_is_drawn() -> void:
	var paths := ShaderWarmup.shader_paths()
	check(paths.size() >= 30, "the warm-up draws the game's shaders (%d)" % paths.size())
	check("res://src/fire/flame_core.gdshader" in paths, "the fire's shaders are drawn")
	check("res://src/structures/window_glass.gdshader" in paths, "the glass is drawn")
	for path: String in ShaderWarmup.SKIP_SHADERS:
		check(ResourceLoader.exists(path), "SKIP_SHADERS names %s, which is gone" % path)
		check(not path in paths, "%s is skipped" % path)


## The warm-up builds every thing without an error (headless: nothing drawn, but every material and
## effect made by its own code), and frees what it made.
func test_builds_every_thing() -> void:
	var world := Node3D.new()
	add_child(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	var w := ShaderWarmup.new()
	world.add_child(w)
	w.global_position = Vector3(0, 0, -2)
	var made := w.build(world, cam)
	check(made.size() >= ShaderWarmup.shader_paths().size(), "a thing for each shader at least (%d)" % made.size())
	await process_frames(2)
	world.queue_free()
	await process_frames(2)
