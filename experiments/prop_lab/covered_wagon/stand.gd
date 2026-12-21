extends SceneTree
## A quick look at the covered wagon alone (#2149): on a plain ground under a low sun behind it and
## from the side at noon, before the valley's views (experiments/prop_lab/covered_wagon/README.md).
##   xvfb-run -a godot --path . --rendering-driver vulkan -s res://experiments/prop_lab/covered_wagon/stand.gd -- --out=DIR [--kit=ID]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "/tmp/wagon_stand"
	var kit := &"covered_wagon"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--kit="):
			kit = StringName(a.substr(6))
	DirAccess.make_dir_recursive_absolute(out)
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.7, 0.8)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.62, 0.72)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.45, 0.33)
	ground.material_override = gm
	root.add_child(ground)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	root.add_child(floor_body)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.light_color = Color(1.0, 0.82, 0.6)
	root.add_child(sun)
	var w: Node3D = null
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	get_root().size = Vector2i(960, 540)
	# [name, sun pitch, sun yaw, cam, look at, fov]
	var views := [
		["backlit", -12.0, -90.0, Vector3(-7.0, 1.7, 4.5), Vector3(0.3, 1.8, 0.0), 50.0],
		["noon_side", -70.0, 20.0, Vector3(0.3, 1.65, 7.5), Vector3(0.3, 1.45, 0.0), 55.0],
		["inside_backlit", -12.0, -90.0, Vector3(-1.1, 1.65, 0.0), Vector3(1.6, 1.9, 0.0), 80.0],
		["inside_side_sun", -28.0, 180.0, Vector3(-1.1, 1.65, 0.0), Vector3(1.6, 1.9, 0.0), 80.0],
		["three_quarter", -35.0, 140.0, Vector3(5.5, 2.4, 5.0), Vector3(0.0, 1.4, 0.0), 50.0],
	]
	for v: Array in views:
		if w == null:
			w = load("res://src/props/prop_kit.gd").make(kit)
			root.add_child(w)
		sun.rotation_degrees = Vector3(v[1], v[2], 0.0)
		sun.light_energy = 1.0 if v[1] < -30.0 else 1.3
		cam.fov = v[5]
		cam.position = v[3]
		cam.look_at(v[4])
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		get_root().get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
		print("saved ", v[0])
	quit()
