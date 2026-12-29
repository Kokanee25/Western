extends SceneTree
## Fixed light on one real terrain block and the saloon's boardwalk.
## Both versions share the same camera, sunlight and fixed timestep.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ProjectSettings.globalize_path("res://build/occidental/ground")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var stage := Node3D.new()
	root.add_child(stage)
	var vp := SubViewport.new()
	var lighting := "--lighting" in OS.get_cmdline_user_args()
	# Run the surface comparison at its delivery resolution on both sides.
	var small := "--surface" in OS.get_cmdline_user_args() and not "--shopfront" in OS.get_cmdline_user_args()
	vp.size = Vector2i(1280, 720) if small else Vector2i(1920, 1080)
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.own_world_3d = true
	stage.add_child(vp)
	var cam := Camera3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a0c3de")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c1daf8")
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_agx_contrast = 1.5
	env.ssao_enabled = true
	env.ssao_radius = 0.35
	env.ssao_intensity = 2.0
	cam.environment = env
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 24.0
	sun.light_color = Color("fff0d6")
	sun.light_energy = 2.5
	vp.add_child(sun)
	var toward := Vector3(-0.85, 0.8, 0.55).normalized()
	sun.look_at(-toward, Vector3.UP)
	load("res://src/render/real_look.gd").swap_shaders(true)
	var terrain = load("res://src/world/valley_terrain.gd").main()
	var art = load("res://src/art/valley_ground_art.gd").main()
	art.set_sun(toward)
	var land = load("res://src/world/valley_ground.gd").new()
	land.terrain = terrain
	land.tuning = load("res://config/valley_terrain.tres")
	land.material = art.material
	vp.add_child(land)
	var centre := Vector2(12, -7.5)
	var block: Vector2 = (centre - Vector2(terrain.x0, terrain.z0)) / land.chunk_size()
	land._build_block(0, Vector2i(block.floor()), null)
	load("res://src/world/valley_region.gd").set_to(centre, 0.5, "saloon steps")
	var porch := lighting or "--porch" in OS.get_cmdline_user_args()
	var groups := []
	for trial in ([true] if porch else [false, true]):
		var scatter = load("res://src/art/valley_scatter.gd").new()
		scatter.occidental_verge = trial
		var tuning = load("res://config/valley_scatter.tres").duplicate()
		scatter.setup(terrain, art, tuning)
		vp.add_child(scatter)
		scatter.set_process(false)
		for s in scatter._species:
			if s.d.name in ["pebbles", "grasstwo", "clods"]:
				scatter._make(Vector3i(s.index, 0, -1))
		print("Trial ", trial, " ", scatter.placed)
		groups.append(scatter)
	if lighting:
		var study = load("res://tools/occidental/saloon_study.gd")
		var town = load("res://src/world/valley_town.gd").new()
		town.occidental_wood = true
		vp.add_child(town)
		art.material.set_shader_parameter(&"occidental_verge", true)
		for x in range(-1, 2):
			for z in range(-1, 2):
				if x or z:
					land._build_block(0, Vector2i(block.floor()) + Vector2i(x, z), null)
		if not study.build(vp, town):
			push_error("Saloon could not be built")
			quit(1)
			return
		if "--canvas-stills" in OS.get_cmdline_user_args():
			quit(await load("res://tools/occidental/canvas_stills.gd").shoot(vp, cam, sun, out))
			return
		var extension := []
		if "--landscape" in OS.get_cmdline_user_args():
			for z in range(-1, 2):
				var extra = land._build_block(0, Vector2i(block.floor()) + Vector2i(2, z), null)
				extension.append(extra.mi)
		quit(await study.shoot(vp, cam, sun, out, groups[0], extension, land))
		return
	# The second study holds the ground fixed and changes only the wood.
	for i in 2:
		art.material.set_shader_parameter(&"occidental_verge", porch or i == 1)
		var town = load("res://src/world/valley_town.gd").new()
		town.occidental_wood = porch and i == 1
		vp.add_child(town)
		if not porch:
			groups[0].visible = i == 0
			groups[1].visible = i == 1
		for view in [
			["verge", Vector3(10.25, 1.85, -5.8), Vector3(11.9, 0.25, -7.4), 55.0],
			["steps", Vector3(7.4, 1.72, -4.6), Vector3(9.4, 0.04, -7.15), 48.0],
		]:
			cam.position = view[1]
			cam.look_at(view[2], Vector3.UP)
			cam.fov = view[3]
			for j in 2:
				vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
			var picture := vp.get_texture().get_image()
			picture.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
			var path := "%s/%s_%s.png" % [out, view[0], "control" if i == 0 else "trial"]
			if picture.save_png(path) != OK:
				quit(1)
				return
			print("Saved ", path)
		town.free()
	quit()
