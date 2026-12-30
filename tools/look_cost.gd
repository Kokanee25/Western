extends SceneTree
## What a look costs to draw, in the valley (docs/briefs/renderer.md, "Cost"; #2301): the crossroads, the street,
## the saloon's steps, inside its bar, riding the East Road and the crossroads by night (PLACES), each as the
## player stands there at 1280x720: the whole frame and its 99th percentile, render CPU (with the frame's set-up),
## GPU, draws, primitives and memory. Run it once per look and compare; put the plain game first and last, so the
## spread between those two says how much of a difference is noise:
##
##   godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/look_cost.gd -- --world=valley --real [--tag=NAME]
##       [--places=crossroads,steps] [--shots=DIR] [--frames=240] [--ride-secs=12] [--msaa=4] [--out=file.json]
##       [--stills [--warm=40]] [--region=saloon,30] [--place=NAME:HOUR:ex,ey,ez:tx,ty,tz ...] [--size=960x540]
##
## `--tag` names the run in its lines ("RESULT NAME place ..."), so one GPU job can run several looks in turn;
## `--shots` keeps a still of each place. `--stills` only draws them (a look under lavapipe: `--region=` loads the
## valley near one place, ValleyRegion). The look flags are Settings' own (read from the command line, nothing
## saved). Under lavapipe the "GPU" time is the software rasteriser's CPU time; the render CPU (the engine's own
## work a frame) is the number the frame budget holds (config/frame_budget.tres). Untyped where it touches game
## classes: -s scripts compile before the autoloads exist.

var frames := 240
var warm := 60
var stills := false
var out := ""
# --no-people: people and horses hidden, so two trees are measured like for like (who stands where differs run to run).
var no_people := false
# --takes: after a place is measured, each street mirror in reach is taken again and the worst frame of that printed.
var takes := false
# --msaa=2|4|8: the game viewport multisampled.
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
var extra := {}
var size := Vector2i(1280, 720)
var tag := "plain"
var shots_dir := ""
var ride_secs := 12.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--places="):
			places = Array(a.substr(9).split(",", false))  # (`--places=` alone: only the --place= views)
		elif a.begins_with("--place="):
			# (#2305) a view of one's own, added to the list: --place=NAME:HOUR:ex,ey,ez:tx,ty,tz (the valley's
			# metres, each height over the ground there), after any --places=.
			var f := a.substr(8).split(":")
			if f.size() == 4:
				var e := f[2].split_floats(",")
				var t := f[3].split_floats(",")
				extra[f[0]] = [float(f[1]), Vector3(e[0], e[1], e[2]), Vector3(t[0], t[1], t[2]), false]
				places.append(f[0])
		elif a.begins_with("--tag="):
			tag = a.substr(6)
		elif a.begins_with("--shots="):
			shots_dir = a.substr(8)
		elif a.begins_with("--ride-secs="):
			ride_secs = float(a.substr(12))
		if a.begins_with("--frames="):
			frames = int(a.substr(9))
		elif a == "--stills":
			stills = true
		elif a.begins_with("--warm="):
			warm = int(a.substr(7))
		elif a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--size="):
			# (#2305) the stills' size, for a quicker working round under lavapipe (the costs are measured at 1280x720)
			var wh := a.substr(7).split("x")
			if wh.size() == 2:
				size = Vector2i(int(wh[0]), int(wh[1]))
		elif a == "--no-people":
			no_people = true
		elif a == "--takes":
			takes = true
		elif a.begins_with("--msaa="):
			msaa = {0: 0, 2: 1, 4: 2, 8: 3}.get(int(a.substr(7)), 0)
	_run.call_deferred()


func _run() -> void:
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.internal_resolution = size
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
	if street == null:
		push_error("look_cost: it measures the valley: --world=valley")
		quit(1)
		return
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
		var p: Array = extra.get(name, PLACES.get(name, []))
		if p.is_empty():
			push_error("look_cost: no place %s" % name)
			continue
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
		if no_people:
			for g in get_nodes_in_group(&"people") + get_nodes_in_group(&"horses"):
				(g as Node3D).visible = false
		for i in warm / 2:
			await process_frame
		await load("res://src/render/room_light.gd").settle(self)
		for i in warm:
			_look_from(player, eye, to)
			await process_frame
		if stills:
			await _still(vp, name)
			continue
		var riding := name == "ride"
		var way := to - eye
		way.y = 0.0
		way = way.normalized()
		var n := int(ride_secs * 60.0) if riding else frames
		var wall: Array[float] = []
		var cpu: Array[float] = []
		var gpu: Array[float] = []
		var draws := 0.0
		var each: Array[float] = []  # (a frame's draws, for the median: a probe taken again is six frames' spike, not the steady cost)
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
			each.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / n
			last = Time.get_ticks_usec()
		await _still(vp, name)
		for l: Array in [wall, cpu, gpu, each]:
			l.sort()
		var r := {"frame_ms": wall[n / 2], "frame_p99_ms": wall[int(n * 0.99)], "render_cpu_ms": cpu[n / 2],
				"render_gpu_ms": gpu[n / 2], "draw_calls": roundi(draws), "draw_calls_median": roundi(each[n / 2]), "draw_calls_max": roundi(each[n - 1]),
				"primitives_k": roundi(prims / 1000.0),
				"video_mb": roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
				"static_mb": roundi(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), "peak_mb": _peak_mb()}
		report.places[name] = r
		if takes:
			await _takes(name, r.frame_ms)
		if OS.get_cmdline_user_args().has("--count-reach"):  # TEMP_TAKES
			_count_reach()  # TEMP_TAKES
		print("RESULT %s %s frame %.2f p99 %.2f cpu %.2f gpu %.2f draws %d prims_k %d video_mb %d static_mb %d peak_mb %d draws_med %d draws_max %d" % [
				tag, name, r.frame_ms, r.frame_p99_ms, r.render_cpu_ms, r.render_gpu_ms, r.draw_calls, r.primitives_k,
				r.video_mb, r.static_mb, r.peak_mb, r.draw_calls_median, r.draw_calls_max])
	if out != "":
		var fh := FileAccess.open(out, FileAccess.WRITE)
		fh.store_string(JSON.stringify(report, " "))
		fh.close()
	quit()


func _still(vp: SubViewport, name: String) -> void:
	if shots_dir != "" and DisplayServer.get_name() != "headless":
		# The picture without the game's words over it.
		var hidden: Array[CanvasLayer] = []
		for l: CanvasLayer in vp.find_children("*", "CanvasLayer", true, false):
			if l.visible:
				l.visible = false
				hidden.append(l)
		for i in 3:
			await process_frame
		DirAccess.make_dir_recursive_absolute(shots_dir)
		vp.get_texture().get_image().save_png("%s/%s_%s.png" % [shots_dir, name, tag])
		for l in hidden:
			l.visible = true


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



## A street mirror taken again (#2305): the worst frame while its six faces are drawn, beside the place's own.
func _takes(place: String, frame_ms: float) -> void:
	var mirrors := get_nodes_in_group(&"street_mirror")
	if mirrors.is_empty():
		return
	var worst := 0.0
	for m in mirrors:
		m.call(&"take")
		worst = maxf(worst, await _worst(10))
	print("RESULT %s %s take: the worst frame %.1f ms (the place's %.1f), %d mirrors" % [tag, place, worst, frame_ms, mirrors.size()])
	if OS.get_cmdline_user_args().has("--take-tries"):  # TEMP_TAKES
		for m in mirrors:  # TEMP_TAKES
			m.call(&"take")  # TEMP_TAKES
		print("RESULT %s %s try both in one frame: worst %.1f ms" % [tag, place, await _worst(16)])  # TEMP_TAKES
	if not OS.get_cmdline_user_args().has("--take-tries"):  # TEMP_TAKES
		return  # TEMP_TAKES
	await _take_tries(place, mirrors)  # TEMP_TAKES


func _worst(n: int) -> float:
	var worst := 0.0
	var last := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	return worst


func _take_tries(place: String, mirrors: Array) -> void:  # TEMP_TAKES
	var vp: SubViewport = root.find_child("GameViewport", true, false)
	var rid := vp.get_viewport_rid()
	var quiet := []
	for i in 10:
		quiet.append(await _worst3(rid, 10))
	print("RESULT %s %s no take, ten windows of ten frames [worst ms, its cpu, its gpu]: %s" % [tag, place, quiet])
	for reach: float in [90.0, 45.0, 25.0]:
		for m in mirrors:
			m.set(&"max_distance", reach)
		await _worst(24)
		for m in mirrors:
			var got := []
			for i in 6:
				m.set(&"max_distance", reach + (0.01 if i % 2 == 0 else 0.0))
				got.append(await _worst3(rid, 10))
			print("RESULT %s %s reach %d, %s, six takes [worst ms, its cpu, its gpu]: %s" % [tag, place, reach, m.name, got])
	for m in mirrors:
		m.set(&"max_distance", 90.0)
	await _worst(24)


func _worst3(rid: RID, n: int) -> Array:  # TEMP_TAKES
	var worst := [0.0, 0.0, 0.0]
	var last := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		if ms > worst[0]:
			worst = [snappedf(ms, 0.1), snappedf(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu(), 0.1),
					snappedf(RenderingServer.viewport_get_measured_render_time_gpu(rid), 0.1)]
		last = now
	return worst


func _count_reach() -> void:  # TEMP_TAKES
	for m in get_nodes_in_group(&"street_mirror"):
		var eye: Vector3 = (m as Node3D).global_transform * (m.get(&"origin_offset") as Vector3)
		var mask: int = m.get(&"cull_mask")
		var counts := {}
		var stack: Array[Node] = [root]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children(true))
			var g := n as GeometryInstance3D
			if g == null or not g.is_visible_in_tree() or (g.layers & mask) == 0:
				continue
			var box := g.global_transform * g.get_aabb()
			var d := (box.get_center() - eye).length() - box.size.length() * 0.5
			var surfaces := 1
			if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
				surfaces = (g as MeshInstance3D).mesh.get_surface_count()
			for reach: float in [20.0, 30.0, 40.0, 60.0, 90.0]:
				if d <= reach:
					counts[reach] = (counts.get(reach, Vector2i.ZERO) as Vector2i) + Vector2i(1, surfaces)
			var far: float = g.visibility_range_end
			if far > 0.0:
				counts["ranged"] = int(counts.get("ranged", 0)) + 1
		print("RESULT reach %s: %s" % [m.name, counts])
