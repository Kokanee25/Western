extends SceneTree
## Men side by side under the real look (#1843): by a warm lamp at night and by sun and sky in the day,
## at 1.6, 3, 6 and 10 m (`--close`: their heads at 1 m), hatless as the townsfolk go. For judging a
## factory man (tools/blender/factory.py) against the Studio men he stands beside.
##   xvfb-run -a godot --path . --rendering-driver vulkan -s res://tools/characters/factory_shots.gd -- \
##       --out=DIR [--models=oldtimer_factory,heavy_factory,barkeep_s2_talking] [--close]
## Writes DIR/<night|day>_<metres>m.png.
var out := "build/factory_shots"
var models := ["oldtimer_factory", "heavy_factory", "barkeep_s2_talking"]
var close := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--models="):
			models = Array(a.substr(9).split(","))
		elif a == "--close":
			close = true
	_run.call_deferred()


func _run() -> void:
	root.get_node(^"Settings").autosave = false
	load("res://src/render/real_look.gd").swap_shaders(true)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(960, 540)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.25, 0.18, 0.12)
	floor.material_override = fm
	root.add_child(floor)
	var x := -0.9 * (models.size() - 1) / 2.0
	for m: String in models:
		var hb: Node3D = load("res://src/bodies/human_body.gd").new()
		hb.body_model = StringName(m)
		hb.person_id = StringName("shot_" + m)
		hb.hat_color = Color(0, 0, 0, 0)  # (FolkRoster: the townsfolk go hatless)
		hb.bandana_color = Color(0, 0, 0, 0)
		hb.rng_seed = 1312
		root.add_child(hb)
		hb.global_position = Vector3(x, 0, 0)
		x += 0.9
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 2.0
	lamp.omni_range = 6.0
	lamp.position = Vector3(0.3, 2.3, -1.2)
	lamp.shadow_enabled = true
	root.add_child(lamp)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.5
	root.add_child(sun)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	for i in 20:
		await process_frame
	for mode: String in ["night", "day"]:
		var night := mode == "night"
		sun.visible = not night
		lamp.visible = night
		env.ambient_light_energy = 0.15 if night else 1.0
		env.ambient_light_color = Color(0.25, 0.27, 0.35) if night else Color(0.6, 0.7, 0.9)
		env.background_color = Color(0.02, 0.02, 0.03) if night else Color(0.5, 0.65, 0.85)
		for d: float in ([1.0] if close else [1.6, 3.0, 6.0, 10.0]):
			cam.position = Vector3(0, 1.62, -d)
			cam.look_at(Vector3(0, 1.66 if close else (1.62 if d < 2.0 else 1.3), 0), Vector3.UP)
			cam.fov = 30.0 if close else (50.0 if d < 2.0 else 40.0)
			for i in 8:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%dm.png" % [out, mode, int(d)])
	quit()
