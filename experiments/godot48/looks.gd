extends "res://tools/screenshots.gd"
## #1761 (the Godot 4.8 trial; never merged): the same view in the valley with 4.8's screen-space contact
## shadows off and on, in one load, and the multi-bounce AO as this run was started (a setting read once at
## start: experiments/godot48/setting.gd writes it to override.cfg between runs). The game's own staging,
## tools/screenshots.gd's. Prints each still's render time and the video memory.
##
##   xvfb-run -a godot --rendering-driver vulkan -s res://experiments/godot48/looks.gd -- --lot=saloon \
##       --out=DIR [--only=bar_day,...] [--size=1280x720] [--timing]

const CS := "rendering/lights_and_shadows/contact_shadow/"
const MB := "rendering/lights_and_shadows/multi_bounce_occlusion/enabled"

## name -> screenshots.gd's fields: [name, hour, lot, camera, look at, fov, setup], in the building's space
## (x along the front, z back from it, y over the walk's street edge). A setup that's a Vector3: a man
## stood there, facing the street; the camera stays where it is.
const LOOKS := [
	# The undertaker's trestles (floor 1.15): his showroom, a coffin's trestles close, the ones in the window.
	["showroom", 14.0, "undertaker", Vector3(11.6, 2.75, 5.7), Vector3(8.0, 1.6, 0.6), 72.0, ""],
	["trestles", 14.0, "undertaker", Vector3(7.9, 2.0, 1.5), Vector3(9.6, 1.35, 3.4), 46.0, ""],
	["trestles_late", 16.5, "undertaker", Vector3(7.9, 2.0, 1.5), Vector3(9.6, 1.35, 3.4), 46.0, ""],
	# Main Street in the sun, and a man's boots on saloon B's boardwalk (0.95).
	["street", 17.6, "saloon", Vector3(34.0, 1.7, -11.0), Vector3(-40.0, 3.0, -8.0), 62.0, ""],
	["boots", 17.6, "saloon", Vector3(7.6, 1.7, -4.1), Vector3(9.4, 1.05, -1.7), 34.0, Vector3(9.4, 0.95, -1.7)],
	["man", 17.6, "saloon", Vector3(5.2, 1.9, -5.6), Vector3(9.4, 1.75, -1.7), 40.0, Vector3(9.4, 0.95, -1.7)],
	# Glasses and a bottle on saloon B's bar (its top 2.045), by day and by lamp.
	["bar_day", 14.0, "saloon", Vector3(3.7, 2.55, 7.2), Vector3(2.6, 2.08, 8.75), 40.0, ""],
	["bar_night", 21.5, "saloon", Vector3(3.7, 2.55, 7.2), Vector3(2.6, 2.08, 8.75), 40.0, ""],
]


func _run() -> void:
	var out := "build/godot48"
	var lot := "saloon"
	var only: PackedStringArray = []
	var size := Vector2i(1280, 720)
	var timing := false
	var tag := "mb" if ProjectSettings.get_setting(MB, false) else "ao"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--lot="):
			lot = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
		elif a.begins_with("--size="):
			var wh := a.substr(7).split("x")
			size = Vector2i(int(wh[0]), int(wh[1]))
		elif a == "--timing":
			timing = true
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	load("res://src/people/valley_folk.gd").folk_default = false
	load("res://src/world/valley_world.gd").railway_default = false
	load("res://src/bodies/face_life.gd").enabled = false
	load("res://src/bodies/line_gesture.gd").enabled = false
	DirAccess.make_dir_recursive_absolute(out)
	var todo: Array = LOOKS.filter(func(v: Array) -> bool: return v[2] == lot and (only.is_empty() or only.has(v[0])))
	var region: Variant = load("res://src/world/valley_region.gd")
	if not region.from_args():
		region.set_from("%s,30" % lot)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var vp := await _ready_valley(main, lot, size)
	if vp == null:
		quit(1)
		return
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for v: Array in todo:
		var stand: Variant = v[6]
		var w := v.duplicate()
		w[6] = ""
		ProjectSettings.set_setting(CS + "enabled", false)
		await _view(w)
		if stand is Vector3:
			await _stand_at(_building.to_global(stand))
		# off, on, and off again: what the second off differs by is the view's own noise.
		for way: Array in [["off", false], ["cs", true], ["off2", false]]:
			ProjectSettings.set_setting(CS + "enabled", way[1])
			for i in 12:
				await process_frame
			await RenderingServer.frame_post_draw
			var path := "%s/%s_%s_%s.png" % [out, v[0], tag, way[0]]
			vp.get_texture().get_image().save_png(path)
			var line := "RESULT %s %s %s" % [v[0], tag, way[0]]
			if timing:
				var cpu: Array[float] = []
				var gpu: Array[float] = []
				for i in 120:
					await process_frame
					cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
					gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				cpu.sort()
				gpu.sort()
				line += " cpu %.2f ms gpu %.2f ms (medians of 120)" % [cpu[60], gpu[60]]
			line += " video %.0f MB textures %.0f MB" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
					Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0]
			print(line)
	print("RESULT ", region.memory_line("end"))
	quit()


## screenshots.gd's man, stood at a place instead of along the camera's line, the camera left alone.
func _stand_at(at: Vector3) -> void:
	var cam := _cam.global_transform
	var fov := _cam.fov
	var flat := Vector3(at.x - cam.origin.x, 0.0, at.z - cam.origin.z)
	_cam.look_at(Vector3(at.x, cam.origin.y, at.z), Vector3.UP)
	man_dist = flat.length()
	await _stand_man()
	_cam.global_transform = cam
	_cam.fov = fov
	for i in 30:
		await process_frame
