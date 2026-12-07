extends SceneTree
## The general store in the game's own light (the building lab's step 4-5, #1035): the game's main scene in the
## valley (its real look, exposure and grade), the jail built on its lot by ValleyWorld, drawn from
## the target sheet's views (sheet/request.json) by our camera, the rooms lit as the doctor's are
## (#824, #829: lamps by night, the windows by day). Its doctor's twins: doctor/render_valley.gd
## (the sheet's views) and doctor/light_views.gd (--cpu). Untyped where it names game classes: -s
## scripts compile before autoloads.
##
##   xvfb-run -a godot --rendering-driver vulkan -s res://experiments/building_lab/store/render_valley.gd -- \
##       --out=DIR [--views=front,office] [--size=1280x720] [--cpu]
##
## --cpu: each view's render CPU too (RenderingServer's measure, x0.65 for Sean's core as perf_bench
## scales) over 30 frames, printed and written to cpu.txt.
## --film=DIR [--film-secs=S]: the first view's frames for S seconds (default 12; run with --fixed-fps 30),
## a shot fired in the room halfway to stir its dust (#1576: the motes' film); encode DIR's frame_*.png.
## ~10 min a view under lavapipe (start it with the real look: the default); never two runs at once.

## name -> [camera, look at (the building's space: x along the front from its EAST corner (west is +x),
## z back from the front, y over the street edge's ground; the shop's floor at 1.1, the loft's at 5.0, the
## cellar's at -1.4), fov, hour, inside]. Outside by the sheet's late-afternoon sun from the south-west;
## inside each camera at the room's far end, clear of every door's leaf (the leaves are set aside for
## the inside views), by day; the shop again by lamplight.
const VIEWS := {
	"front": [Vector3(8.4, 1.75, -17.0), Vector3(8.4, 5.2, 0.0), 52.0, 17.5, false],
		"dock": [Vector3(5.0, 1.0, -5.5), Vector3(10.0, 0.2, 0.0), 62.0, 15.0, false],
	"rear": [Vector3(8.4, 2.6, 28.0), Vector3(8.4, 4.5, 17.0), 58.0, 17.5, false],
	"corner": [Vector3(-12.0, 1.75, -12.0), Vector3(6.0, 4.5, 4.0), 55.0, 17.5, false],
	"shop": [Vector3(8.4, 2.75, 1.0), Vector3(8.4, 2.6, 10.0), 72.0, 10.5, true],
	"counter": [Vector3(8.4, 2.75, 10.3), Vector3(8.4, 2.7, 0.5), 72.0, 10.5, true],
	"clerk": [Vector3(1.3, 2.7, 3.2), Vector3(8.0, 2.2, 6.0), 72.0, 10.5, true],
	"post": [Vector3(9.2, 1.9, 7.0), Vector3(16.4, 1.75, 9.3), 62.0, 10.5, true],   # (#1182: the post office's case and the back counter's books)
	"counter_top": [Vector3(13.5, 3.05, 10.6), Vector3(13.5, 2.0, 8.7), 45.0, 10.5, true],   # (#1192: from the clerk's side, down on the back counter's books, ink and cash; clear of the posts at x 11.173 and the desk and stool at 14.8+)
	"stove": [Vector3(5.5, 2.75, 5.0), Vector3(11.0, 2.2, 9.0), 70.0, 10.5, true],
	"loft": [Vector3(8.4, 6.65, 10.4), Vector3(8.4, 6.2, 0.5), 72.0, 10.5, true],
	"cellar": [Vector3(13.0, 0.35, 8.6), Vector3(7.0, 0.0, 0.6), 74.0, 12.0, true],
	"shop_night": [Vector3(8.4, 2.75, 1.0), Vector3(8.4, 2.6, 10.0), 72.0, 20.5, true],
}

var out_dir := "build/store_renders"
var only: PackedStringArray = []
## --hour=H: every view at that hour instead of its own (#1576: the sun through the windows at two times).
var hour := -1.0
var size := Vector2i(1280, 720)
var cpu := false
var film := ""
var film_secs := 12.0
## --variants=NAME:dial=v,dial=v;NAME2:...: each view once a variant (the doctor's light_views.gd dials:
## day_fill, window_day, room.<RoomLightTuning dial>), saved as <view>_<NAME>.png: the light trials (#1035).
var variants: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--hour="):
			hour = float(a.substr(7))
		elif a.begins_with("--views="):
			only = a.substr(8).split(",")
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("--variants="):
			for part in a.substr(11).split(";"):
				var kv := part.split(":")
				var dials := {}
				for d in kv[1].split(","):
					var e := d.split("=")
					dials[e[0]] = float(e[1])
				variants.append([kv[0], dials])
		elif a.begins_with("--film="):
			film = a.substr(7)
		elif a.begins_with("--film-secs="):
			film_secs = float(a.substr(12))
		elif a == "--cpu":
			cpu = true
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	# Only this building's part of the valley is built (#1615, ValleyRegion: its lot and the next door
	# by 30 m when every view is inside, 60 m else; `--region=all` for the whole valley).
	var cams := []
	for v: String in VIEWS:
		if only.is_empty() or only.has(v):
			cams.append(VIEWS[v][0])
	load("res://src/world/valley_region.gd").for_render("general_store", cams)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var overlay := main.get_node_or_null(^"DebugOverlay") as CanvasLayer
	if overlay:
		overlay.visible = false
	var vp: SubViewport = main.get_node(^"GameViewport")
	vp.size = size
	var valley: Node3D = main.find_child("Valley", true, false)
	var player = valley.get_node_or_null(^"Player")
	if player:
		player.input_enabled = false
		for w in player.get(&"weapons"):
			w.visible = false
		player.global_position = Vector3(0, -50, 0)
	var building: Node3D = valley.get(&"buildings").get("general_store")
	if building == null:
		push_error("no general_store in the valley")
		quit(1)
		return
	var leaves: Array = []
	for m in building.get_members():
		if String(m.member_id).contains("/door_"):
			building.unbatch(m)
			leaves.append(m)
	# The valley's place names (its markers' labels) are a map's, not the picture's.
	for l in valley.find_children("*", "Label3D", true, false):
		l.visible = false
	var clock = valley.find_child("DayCycle", true, false)
	if clock:
		clock.set_physics_process(false)
	var cam := Camera3D.new()
	cam.name = "StoreCamera"
	cam.far = 900.0
	valley.add_child(cam)
	cam.current = true
	for i in 40:
		await physics_frame
	print("lamps in the building: %d" % building.find_children("*", "OilLamp", true, false).size())
	var vp_rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	var cpu_lines: PackedStringArray = []
	if variants.is_empty():
		variants = [["", {}]]
	for var_: Array in variants:
		_apply(building, var_[1])
		for v: String in VIEWS:
			if not only.is_empty() and not only.has(v):
				continue
			var view: Array = VIEWS[v]
			for m in leaves:
				m.visible = not bool(view[4])
			if clock:
				clock.set_time(hour if hour >= 0.0 else float(view[3]))
			cam.global_position = building.to_global(view[0])
			cam.look_at(building.to_global(view[1]), Vector3.UP)
			cam.fov = float(view[2])
			# Lavapipe: wait out the clock's re-blend of the look after the jump (~5 s, CLAUDE.md).
			for i in 40:
				await process_frame
			await create_timer(5.0).timeout
			# The lamps' bounces cast (RoomLight: a few a tick, the valley's in one queue, #1615).
			await load("res://src/render/room_light.gd").settle(self)
			for i in 8:
				await process_frame
			var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			if cpu:
				var ms: Array[float] = []
				var gpu: Array[float] = []  # (#1576: the GPU's time too)
				for i in 30:
					await process_frame
					ms.append(RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu())
					gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp_rid))
				ms.sort()
				gpu.sort()
				var line := "%s%s: render CPU median %.2f ms here, %.2f at Sean's (x0.65); GPU %.2f ms; %d draws" % [v, "" if var_[0] == "" else " " + String(var_[0]), ms[15], ms[15] * 0.65, gpu[15], draws]
				print(line)
				cpu_lines.append(line)
			if film != "":
				await _film(cam)
				quit()
				return
			var path := "%s/%s%s.png" % [out_dir, v, "" if var_[0] == "" else "_" + String(var_[0])]
			vp.get_texture().get_image().save_png(path)
			print("saved %s (%d draws)" % [path, draws])
	if cpu:
		FileAccess.open(out_dir + "/cpu.txt", FileAccess.WRITE).store_string("\n".join(cpu_lines) + "\n")
	quit()


## The view's frames, a shot fired from the camera's side of the room halfway (the dust stirs).
func _film(cam: Camera3D) -> void:
	DirAccess.make_dir_recursive_absolute(film)
	var vp := cam.get_viewport()
	var n := int(film_secs * 30.0)
	for i in n:
		if i == n / 2:
			root.get_node(^"Events").shot_fired.emit(cam.global_position + cam.global_basis.x * 0.6, -cam.global_basis.z, null)
		await process_frame
		vp.get_texture().get_image().save_png("%s/frame_%04d.png" % [film, i])
	print("filmed %d frames to %s" % [n, film])


func _apply(building: Node3D, dials: Dictionary) -> void:
	var probe := building.get_node_or_null(^"InteriorAmbient") as ReflectionProbe
	for k: String in dials:
		if k == "day_fill":
			probe.set_meta(&"day_ambient", float(dials[k]))
		elif k == "window_day":
			building.set_meta(&"room_window_gain", float(dials[k]))
		elif k == "sun_dust":
			# (#1576: 0 full, 1 low, 2 off; SunShafts redoes itself on the change.)
			root.get_node(^"Settings").set_sun_dust([&"full", &"low", &"off"][int(dials[k])], false)
		elif k.begins_with("room."):
			# RoomLight's dials (#1611: `room.bounce_fill=0` the before; RoomLight can't be named here).
			load("res://config/room_light.tres").set(StringName(k.substr(5)), float(dials[k]))
		else:
			push_error("unknown dial " + k)
	print("variant: %s" % [dials])
	var rl := root.get_tree().get_first_node_in_group(&"room_light")
	if rl:
		rl.call(&"redo")
