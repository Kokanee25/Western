extends "res://tools/screenshots.gd"
## #1761 (the Godot 4.8 trial; never merged): the same view in the valley with 4.8's screen-space contact
## shadows off and on, in one load, and the multi-bounce AO as this run was started (a setting read once at
## start: experiments/godot48/setting.gd writes it to override.cfg between runs). The game's own staging,
## tools/screenshots.gd's. Prints each still's render time and the video memory.
##
##   xvfb-run -a godot --rendering-driver vulkan -s res://experiments/godot48/looks.gd -- --lot=saloon \
##       --out=DIR [--only=bar_day,...] [--size=1280x720] [--timing[=FRAMES]] [--noise]
## --settle=N: drawn frames after each switch (the anti-aliasing carries the old picture over); --keep=N: that many
## frames saved, to average its jitter out. --strong: contact shadows at their longest and thickest, to see they work.
## --noise: a second "off" still, what a view differs from itself by. The waits aren't drawn (a drawn frame is
## seconds under lavapipe). Runs on 4.7.2 too, for the render CPU's before (the new settings do nothing there).

const CS := "rendering/lights_and_shadows/contact_shadow/"
const MB := "rendering/lights_and_shadows/multi_bounce_occlusion/enabled"

## name -> screenshots.gd's fields: [name, hour, lot, camera, look at, fov, setup], in the building's space
## (x along the front, z back from it, y over the walk's street edge). A setup that's a Vector3: a man
## stood there, facing the street; the camera stays where it is.
const LOOKS := [
	# The undertaker's trestles (floor 1.15): his showroom, a coffin's trestles close, the ones in the window.
	["showroom", 14.0, "undertaker", Vector3(11.6, 2.75, 5.7), Vector3(8.0, 1.6, 0.6), 72.0, ""],
	["trestles", 14.0, "undertaker", Vector3(7.9, 2.0, 1.5), Vector3(9.6, 1.35, 3.4), 46.0, ""],
	# Main Street in the sun, and a man's boots in it on saloon B's boardwalk (0.95). The sun gets to the walk
	# only at its east end, from three to half past four, and never to the floor under the trestles.
	["street", 16.0, "saloon", Vector3(34.0, 1.7, -11.0), Vector3(-40.0, 3.0, -8.0), 62.0, ""],
	["boots", 16.0, "saloon", Vector3(10.4, 1.7, -2.9), Vector3(12.1, 1.05, -1.6), 38.0, Vector3(12.05, 0.95, -1.6)],
	["man", 16.0, "saloon", Vector3(8.7, 1.9, -3.2), Vector3(12.0, 1.75, -1.7), 42.0, Vector3(12.05, 0.95, -1.6)],
	# Glasses and a bottle on saloon B's bar (its top 2.045), by day and by lamp.
	["bar_day", 14.0, "saloon", Vector3(3.7, 2.55, 7.2), Vector3(2.6, 2.08, 8.75), 40.0, ""],
	["bar_night", 21.5, "saloon", Vector3(3.7, 2.55, 7.2), Vector3(2.6, 2.08, 8.75), 40.0, ""],
]


func _run() -> void:
	var out := "build/godot48"
	var lot := "saloon"
	var only: PackedStringArray = []
	var size := Vector2i(1280, 720)
	var timing := 0
	var ways := [["off", false], ["cs", true]]
	var settle := 8
	var keep := 1
	_t0 = Time.get_ticks_msec()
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
		elif a.begins_with("--timing"):
			timing = int(a.substr(9)) if a.begins_with("--timing=") else 120
		elif a == "--noise":
			ways.append(["off2", false])
		elif a == "--strong":
			ways.append(["strong", true])
		elif a.begins_with("--settle="):
			settle = int(a.substr(9))
		elif a.begins_with("--keep="):
			keep = int(a.substr(7))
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
	_vp = vp
	_say("loaded")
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
		_say("staged %s" % v[0])
		paused = true  # (the man, the horses: the pair's the same moment)
		for way: Array in ways:
			ProjectSettings.set_setting(CS + "enabled", way[1])
			ProjectSettings.set_setting(CS + "shadow_length", 2 if way[0] == "strong" else 1)
			ProjectSettings.set_setting(CS + "surface_thickness", 0.1 if way[0] == "strong" else 0.01)
			for i in settle:
				await process_frame
			await RenderingServer.frame_post_draw
			var path := "%s/%s_%s_%s.png" % [out, v[0], tag, way[0]]
			vp.get_texture().get_image().save_png(path)
			for k in range(1, keep):
				await process_frame
				await RenderingServer.frame_post_draw
				vp.get_texture().get_image().save_png(path.replace(".png", ".%02d.png" % k))
			var line := "RESULT %s %s %s" % [v[0], tag, way[0]]
			if timing > 0:
				var cpu: Array[float] = []
				var gpu: Array[float] = []
				for i in timing:
					await process_frame
					cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
					gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				cpu.sort()
				gpu.sort()
				line += " cpu %.2f ms gpu %.2f ms (medians of %d; least cpu %.2f)" % [cpu[timing / 2], gpu[timing / 2], timing, cpu[0]]
			line += " video %.0f MB textures %.0f MB" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
					Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0]
			line += " draws %.0f" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			if ClassDB.class_has_integer_constant("Performance", "RENDER_STREAMING_TEXTURE_MEM_USED"):
				line += " streamed %.0f MB" % (Performance.get_monitor(ClassDB.class_get_integer_constant("Performance", "RENDER_STREAMING_TEXTURE_MEM_USED")) / 1048576.0)
			print(line)
		paused = false
	print("RESULT ", region.memory_line("end"))
	quit()


var _t0 := 0
var _vp: SubViewport


## The game's own viewport drawn or not (the waits aren't).
func _drawn(on: bool) -> void:
	RenderingServer.render_loop_enabled = on
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _say(what: String) -> void:
	print("AT %.0f s: %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, what])


## screenshots.gd's staging with its waits not drawn; then enough drawn frames for the probes and the exposure.
func _view(v: Array) -> void:
	_drawn(false)
	if _man:
		_man.queue_free()
		_man = null
	if _clock:
		_clock.set_time(float(v[1]))
	_cam.fov = float(v[5])
	_cam.global_position = _building.to_global(v[3])
	_cam.look_at(_building.to_global(v[4]), Vector3.UP)
	for i in 40:
		await physics_frame
	_say("placed")
	await create_timer(6.0).timeout
	await load("res://src/render/room_light.gd").settle(self, 300)
	_say("lamps settled")
	_drawn(true)
	for i in 16:
		await process_frame
	await RenderingServer.frame_post_draw


## screenshots.gd's man, stood at a place instead of along the camera's line, the camera left alone.
func _stand_at(at: Vector3) -> void:
	var cam := _cam.global_transform
	var fov := _cam.fov
	var flat := Vector3(at.x - cam.origin.x, 0.0, at.z - cam.origin.z)
	_cam.look_at(Vector3(at.x, cam.origin.y, at.z), Vector3.UP)
	man_dist = flat.length()
	_drawn(false)
	await _stand_man()
	# (The ray for what's under him can slip between two of the walk's boards.)
	if absf(_man.global_position.y - at.y) > 0.1:
		_say("he stood %.2f m off the walk: put on it" % (_man.global_position.y - at.y))
		_man.global_position.y = at.y
		for i in 60:
			await physics_frame
		_say("now %.2f m off it" % (_man.global_position.y - at.y))
	_drawn(true)
	_cam.global_transform = cam
	_cam.fov = fov
	for i in 12:
		await process_frame
