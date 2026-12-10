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
	check(paths.size() >= 30, "the warm-up knows the game's shaders (%d)" % paths.size())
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
	check(made.size() >= 20, "the effects and the guard's shaders are made (%d)" % made.size())
	await process_frames(2)
	world.queue_free()
	await process_frames(2)


## The guard (#1812): every shader is drawn by the warm-up's own draws (as play draws it) or, if
## nothing drew it, on a box; the fire's quads and the sun's shafts are drawn as play draws them,
## not on the guard's box. Says which shaders only the guard draws (beside a wall: no town here).
func test_the_guard_draws_what_nothing_else_did() -> void:
	var made: Array = await _wall()
	var w := made[2] as ShaderWarmup
	var have := {}
	ShaderWarmup.draw_keys(made[0], true, have)
	var drawn := ShaderWarmup.shaders_drawn(have)
	for path in ShaderWarmup.shader_paths():
		var shader := load(path) as Shader
		if shader.get_mode() == Shader.MODE_CANVAS_ITEM:
			check(path in ShaderWarmup.guarded, "%s (canvas) is drawn by the guard" % path)
			continue
		if shader.get_mode() == Shader.MODE_SKY:
			continue  # (the sky's: drawn by the environment that has it)
		check(drawn.has(path), "%s is drawn by the warm-up" % path)
	for path in ["res://src/fire/flame_core.gdshader", "res://src/fire/flame_tips.gdshader",
			"res://src/fire/flame_haze.gdshader", "res://src/fire/smoke_sheet.gdshader",
			"res://src/fire/flame.gdshader", "res://src/render/sun_shaft.gdshader",
			"res://src/render/dust_mote.gdshader", "res://src/fire/char_overlay.gdshader",
			"res://src/structures/member_holes.gdshader"]:
		check(not path in ShaderWarmup.guarded, "%s is drawn as play draws it, not on the guard's box" % path)
	check(ShaderWarmup.guarded.size() < ShaderWarmup.shader_paths().size() - 8, "the guard draws only what's left")
	print("  the guard draws (nothing else here does): %s" % ", ".join(ShaderWarmup.guarded))
	(made[0] as Node).queue_free()
	await process_frames(2)


## A wall with a board (voxelised where the plugin is), its posts and a pane, and the warm-up's
## things built beside it: [world, wall, warm-up].
func _wall() -> Array:
	var world := Node3D.new()
	add_child(world)
	var wall := Structure.new()
	wall.structure_id = &"wall"
	world.add_child(wall)
	wall.add_member("post_l", &"post", &"framing", Vector3(0.1, 2.0, 0.1), Vector3(-0.55, 1.0, 0.0))
	wall.add_member("post_r", &"post", &"framing", Vector3(0.1, 2.0, 0.1), Vector3(0.55, 1.0, 0.0))
	wall.add_member("board", &"board", &"weathered_pine", Vector3(1.2, 0.15, 0.022), Vector3(0.0, 1.0, 0.061))
	wall.add_member("pane", &"glass", &"glass", Vector3(0.5, 0.5, 0.004), Vector3(0.0, 1.5, 0.061))
	wall.infer_supports()
	await physics_frames(2)
	var cam := Camera3D.new()
	world.add_child(cam)
	var w := ShaderWarmup.new()
	world.add_child(w)
	w.global_position = Vector3(0, 0, -5)
	w.build(world, cam)
	return [world, wall, w]


## What's drawn under `root` that the warm-up didn't draw (draw keys).
func _unwarmed(root: Node, warm: Dictionary) -> Array:
	var out := []
	for k in ShaderWarmup.draw_keys(root):
		if not warm.has(k):
			out.append(k)
	return out


## The wall shot (#1624): a board's first carve draws the plugin's meshes (the board left and the
## fresh wood inside) in a layout no member at rest has; the warm-up draws a carve the same way.
func test_a_carve_is_warmed() -> void:
	if not StructureMember.voxels_available():
		return  # (no plugin: holes are drawn on the member's own mesh, which is warmed)
	var made: Array = await _wall()
	var wall := made[1] as Structure
	var warm := ShaderWarmup.draw_keys(made[2])
	var board := wall.get_node("board") as StructureMember
	board.carve_hit(Vector3(0.1, 1.0, 0.2), Vector3(0.1, 1.0, -0.1), true, Vector3.BACK, 0.006, 60.0, 0.0)
	var works := wall.get_node_or_null(^"VoxelWorks") as VoxelWorks
	if works:
		works.finish()
	await physics_frames(2)
	check(board.get_node_or_null(^"Piece0/Carved") != null or not board.find_children("Carved", "", true, false).is_empty(),
			"the board was carved (the plugin's meshes are drawn)")
	var left := _unwarmed(board, warm)
	check(left.is_empty(), "a carved board draws only what the warm-up drew: %s" % [left])
	(made[0] as Node).queue_free()
	await process_frames(2)


## The blast (#1624): a pane's shards are drawn as the warm-up drew them.
func test_glass_shards_are_warmed() -> void:
	var made: Array = await _wall()
	var wall := made[1] as Structure
	var warm := ShaderWarmup.draw_keys(made[2])
	var pane := wall.get_node("pane") as StructureMember
	pane.shatter(pane.global_position, Vector3.BACK)
	await physics_frames(6)
	var shards := (made[0] as Node).find_children("*", "MeshInstance3D", true, false).filter(
			func(n: Node) -> bool: return not (made[2] as Node).is_ancestor_of(n) and n.get_parent() is RigidBody3D)
	check(not shards.is_empty(), "the pane broke into shards")
	for s: Node in shards:
		var left := _unwarmed(s, warm)
		check(left.is_empty(), "a shard draws only what the warm-up drew: %s" % [left])
	(made[0] as Node).queue_free()
	await process_frames(2)


## What the warm-up drew stays warm (#1624): one material of each kind it drew is kept for the game
## (a shader's pipelines go with it, and a built-in material's shader with its last material).
func test_what_it_drew_is_kept() -> void:
	var made: Array = await _wall()
	var w := made[2] as ShaderWarmup
	var keep := {}
	ShaderWarmup.draw_keys(w, true, keep)
	var mats := {}
	for g in w.find_children("*", "GeometryInstance3D", true, false):
		for m: Material in ShaderWarmup._materials_of(g):
			mats[ShaderWarmup.mat_key(m)] = true
	check(mats.size() >= 20, "the warm-up drew many materials (%d)" % mats.size())
	for k in mats:
		check(keep.has(k), "a material of the kind %s is kept" % k)
	(made[0] as Node).queue_free()
	await process_frames(3)
	for k in keep:
		check(is_instance_valid(keep[k]), "%s outlives what drew it" % k)


## Every script that fades a drawn thing by its node's transparency is in ShaderWarmup.FADES (a
## faded surface has its own pipelines: #1624's first shot compiled 3 on the muzzle flash's fade).
func test_every_fade_is_listed() -> void:
	var stack: Array[String] = ["res://src"]
	var re := RegEx.create_from_string("(^|[\\s(.])(mi|_star|f|[a-z_]+)\\)?\\.transparency = |^\\s*transparency = ")
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for d in DirAccess.get_directories_at(dir):
			stack.append(dir.path_join(d))
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var path := dir.path_join(f)
			for line in FileAccess.get_file_as_string(path).split("\n"):
				if not re.search(line) or "BaseMaterial3D" in line or "TRANSPARENCY_" in line or "mat" in line.to_lower():
					continue
				check(ShaderWarmup.FADES.has(path), "%s fades a node (%s): warm it in ShaderWarmup and list it in FADES" % [path, line.strip_edges()])
				break
	for path: String in ShaderWarmup.FADES:
		check(ResourceLoader.exists(path), "FADES names %s, which is gone" % path)
