extends SceneTree
## What a look costs to draw (docs/briefs/renderer.md, "Cost"): the game viewport's measured
## render time, CPU and GPU, and the frame's wall clock, averaged over a still of the saloon
## shot and the street shot at 1280x720. Run it once per look and compare:
##
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/look_cost.gd -- [--blocks | --quantise-once] [--msaa=4] [--frames=120] [--views=saloon_night,street_golden_hour] [--out=file.json]
##
## THE VALLEY (#2301): `-- --world=valley --real` measures four places in the valley instead (PLACES: the crossroads,
## the saloon's steps, inside its bar, riding the East Road; the crossroads by night too), each as the player
## stands there, with the whole frame (`frame`, its 99th percentile), render CPU (with the frame's set-up), GPU,
## draws, primitives and memory, and a still of each into --shots=DIR. [--places=crossroads,steps,...] narrows it;
## [--tag=NAME] names the run in its lines ("RESULT NAME place ..."), so one job can run several looks in turn.
## [--no-stills] [--frames=240] [--ride-secs=12].
##
## The look flags are Settings' own (read from the command line, nothing saved). Under lavapipe
## the "GPU" time is the software rasteriser's CPU time, so only the ratio between looks means
## anything for a real card; the render CPU (the engine's own work a frame) is the number the
## frame budget holds (config/frame_budget.tres). Untyped where it touches game classes: -s
## scripts compile before the autoloads exist.

var frames := 120
var views := ["saloon_night", "street_golden_hour"]
var out := ""
# --msaa=2|4|8: the game viewport multisampled (the anti-aliasing question, merge 3).
var msaa := -1
## The valley's (#2301): name -> [hour, from (x, eye's height over the ground, z), to (the same), in the saloon's own metres].
const PLACES := {
	"crossroads": [14.0, Vector3(0.0, 1.7, 3.0), Vector3(12.0, 3.4, -10.0), false],
	"street": [14.0, Vector3(4.0, 1.7, 1.5), Vector3(60.0, 1.5, -1.0), false],
	"steps": [14.0, Vector3(8.9, 1.7, -4.2), Vector3(11.2, 1.1, -9.0), false],
	"bar": [14.0, Vector3(11.0, 2.55, 1.9), Vector3(3.5, 2.3, 9.5), true],
	"ride": [14.0, Vector3(130.0, 2.5, 0.0), Vector3(227.0, 2.5, 22.8), false],
	"night": [21.5, Vector3(0.0, 1.7, 3.0), Vector3(12.0, 3.4, -10.0), false],
}
## A lope, m/s: what the ride's frame has to stream.
const RIDE_SPEED := 8.0
var places := PLACES.keys()
var tag := "plain"
var shots_dir := ""
var ride_secs := 12.0


func _initialize() -> void:
	var valley := false
	for a in OS.get_cmdline_user_args():
		if a == "--world=valley":
			valley = true
			frames = 240
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--places="):
			places = Array(a.substr(9).split(","))
		elif a.begins_with("--tag="):
			tag = a.substr(6)
		elif a.begins_with("--shots="):
			shots_dir = a.substr(8)
		elif a.begins_with("--ride-secs="):
			ride_secs = float(a.substr(12))
		if a.begins_with("--frames="):
			frames = int(a.substr(9))
		elif a.begins_with("--views="):
			views = Array(a.substr(8).split(","))
		elif a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--msaa="):
			msaa = {0: 0, 2: 1, 4: 2, 8: 3}.get(int(a.substr(7)), 0)
	if valley:
		_run_valley.call_deferred()
	else:
		_run.call_deferred()


func _run() -> void:
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.internal_resolution = Vector2i(1280, 720)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	(main.get_node(^"DebugOverlay") as CanvasLayer).visible = false
	var viewport: SubViewport = main.get_node(^"GameViewport")
	if msaa >= 0:
		viewport.msaa_3d = msaa
	RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), true)
	var street: Node3D = main.get_node(^"GameViewport/TestStreet")
	var clock = street.get_node(^"DayCycle")
	var player = street.get_node(^"Player")
	var town = main.find_child("TownLife", true, false)
	if town:
		town.gang_arrives = 1e9
	player.input_enabled = false
	clock.set_physics_process(false)
	var shots: Variant = load("res://tools/screenshots.gd")
	var report := {"look": settings.look_description(), "frames": frames, "views": {}}
	for name in views:
		var v: Array = []
		for s in shots.VIEWS:
			if s[0] == name:
				v = s
		if v.is_empty():
			push_error("no view " + str(name))
			continue
		clock.set_time(v[1])
		player.global_position = v[2]
		player.velocity = Vector3.ZERO
		player.rotation = Vector3(0.0, deg_to_rad(v[3]), 0.0)
		player.input_enabled = true
		player.add_look(Vector2(0.0, v[4] - player.get_pitch_degrees()))
		player.input_enabled = false
		for w in player.weapons:
			w.selected = false
			w.drawn = false
			w.visible = false
		for i in 90:
			await process_frame
		var cpu := 0.0
		var gpu := 0.0
		var wall := 0.0
		var draws := 0.0
		var t0 := Time.get_ticks_usec()
		for i in frames:
			await process_frame
			var t1 := Time.get_ticks_usec()
			wall += float(t1 - t0) / 1000.0
			t0 = t1
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(viewport.get_viewport_rid())
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport.get_viewport_rid())
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var r := {"frame_ms": wall / frames, "render_cpu_ms": cpu / frames, "render_gpu_ms": gpu / frames,
				"draw_calls": draws / frames}
		report.views[name] = r
		print("%-20s %-32s frame %6.2f ms  render cpu %5.2f ms  gpu %6.2f ms  draws %5.0f" % [
				name, report.look, r.frame_ms, r.render_cpu_ms, r.render_gpu_ms, r.draw_calls])
	if out != "":
		var fh := FileAccess.open(out, FileAccess.WRITE)
		fh.store_string(JSON.stringify(report, " "))
		fh.close()
	quit()


func _run_valley() -> void:
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.internal_resolution = Vector2i(1280, 720)
	var t0 := Time.get_ticks_msec()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 3:
		await process_frame
	(main.get_node(^"DebugOverlay") as CanvasLayer).visible = false
	var vp: SubViewport = main.get_node(^"GameViewport")
	if msaa >= 0:
		vp.msaa_3d = msaa
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var street: Node3D = main.find_child("Valley", true, false)
	var ground: Node = street.get_node(^"Ground")
	var clock: Node = street.get_node(^"DayCycle")
	var player: Node3D = street.get_node(^"Player")
	var saloon: Node3D = street.find_child("Building_saloon", true, false)
	player.input_enabled = false
	clock.set_physics_process(false)
	var report := {"tag": tag, "look": settings.look_description(), "frames": frames,
			"gpu": RenderingServer.get_video_adapter_name(), "load_ms": Time.get_ticks_msec() - t0, "places": {}}
	print("RESULT %s loaded in %.1f s on %s" % [tag, report.load_ms / 1000.0, report.gpu])
	for name: String in places:
		var p: Array = PLACES[name]
		clock.set_time(p[0])
		var eye: Vector3 = p[1]
		var to: Vector3 = p[2]
		if p[3]:
			eye = saloon.to_global(eye)
			to = saloon.to_global(to)
		else:
			eye.y += ground.height_at(eye.x, eye.z)
			to.y += ground.height_at(to.x, to.z)
		_look_from(player, eye, to)
		for i in 60:
			await process_frame
		await load("res://src/render/room_light.gd").settle(self)
		for i in 60:
			_look_from(player, eye, to)
			await process_frame
		var riding := name == "ride"
		var way := to - eye
		way.y = 0.0
		way = way.normalized()
		var n := int(ride_secs * 60.0) if riding else frames
		var wall: Array[float] = []
		var cpu: Array[float] = []
		var gpu: Array[float] = []
		var draws := 0.0
		var prims := 0.0
		var last := Time.get_ticks_usec()
		for i in n:
			if riding:
				var at := eye + way * RIDE_SPEED * i / 60.0
				at.y = ground.height_at(at.x, at.z) + (p[1] as Vector3).y
				_look_from(player, at, at + way * 10.0)
			await process_frame
			var now := Time.get_ticks_usec()
			wall.append((now - last) / 1000.0)
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME) / n
			prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / n
			last = Time.get_ticks_usec()
		if shots_dir != "" and DisplayServer.get_name() != "headless":
			DirAccess.make_dir_recursive_absolute(shots_dir)
			vp.get_texture().get_image().save_png("%s/%s_%s.png" % [shots_dir, name, tag])
		for l: Array in [wall, cpu, gpu]:
			l.sort()
		var r := {"frame_ms": wall[n / 2], "frame_p99_ms": wall[int(n * 0.99)], "render_cpu_ms": cpu[n / 2],
				"render_gpu_ms": gpu[n / 2], "draw_calls": roundi(draws), "primitives_k": roundi(prims / 1000.0),
				"video_mb": roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
				"static_mb": roundi(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), "peak_mb": _peak_mb()}
		report.places[name] = r
		print("RESULT %s %s frame %.2f p99 %.2f cpu %.2f gpu %.2f draws %d prims_k %d video_mb %d static_mb %d peak_mb %d" % [
				tag, name, r.frame_ms, r.frame_p99_ms, r.render_cpu_ms, r.render_gpu_ms, r.draw_calls, r.primitives_k,
				r.video_mb, r.static_mb, r.peak_mb])
	if out != "":
		var fh := FileAccess.open(out, FileAccess.WRITE)
		fh.store_string(JSON.stringify(report, " "))
		fh.close()
	quit()


## The player stood with his eye at `eye`, looking at `to`: his camera carries the streaming, the look's
## indoor eye and the fades, as in play.
func _look_from(player: Node3D, eye: Vector3, to: Vector3) -> void:
	var cam := player.get_viewport().get_camera_3d()
	var up: float = cam.global_position.y - player.global_position.y if cam else 1.7
	player.global_position = eye - Vector3.UP * up
	player.velocity = Vector3.ZERO
	var d := to - eye
	player.rotation = Vector3(0.0, atan2(-d.x, -d.z), 0.0)
	player.input_enabled = true
	player.add_look(Vector2(0.0, rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())) - player.get_pitch_degrees()))
	player.input_enabled = false


## The process's peak resident memory, MB (Linux).
func _peak_mb() -> int:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f:
		while not f.eof_reached():
			var l := f.get_line()
			if l.begins_with("VmHWM:"):
				return int(l.get_slice(":", 1).strip_edges().get_slice(" ", 0)) / 1024
	return 0
