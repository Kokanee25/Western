extends SceneTree
## Main Street's dressing judged in the game's own light (#2150): the game's main scene in the valley (its
## real look, exposure and grade), the whole valley built (no region: the street's views see down it), drawn
## from `VIEWS` at noon and golden hour by our camera; the render CPU and the memory each view (--cpu). The
## barber's render_valley.gd cut down to world views. Untyped where it names game classes: -s scripts compile
## before autoloads.
##
##   xvfb-run -a godot --rendering-driver vulkan -s res://experiments/prop_lab/main_street/render_valley.gd -- \
##       --out=DIR [--views=east,walk_n] [--hours=12,17.6] [--size=1280x720] [--cpu] [--no-street-dress] [--street=JSON]
##
## --street=JSON: that file laid over config/valley_street.json for this run (put back at the end): the before
## (`before_street.json`, main's when #2150 began) and the after drawn by one pod, as one request.
##
## The valley needs ~14.7 GB under lavapipe (more than a 15 GB sandbox: the GPU runner draws it, #1565).

## name -> [eye, look at] in world metres (the town's ground is y = -0.006 x - 0.032 z; eyes 1.6 m over it
## or over a walk's planks). North is -z; the sun sets down the street to the west (-x).
const VIEWS := {
	# From the east end, down the street into the sunset.
	"east": [Vector3(122.0, 0.85, 1.0), Vector3(-60.0, 1.6, 0.0)],
	# From the west end (the lumber yard and the assay office), back east.
	"west": [Vector3(-116.0, 2.35, -1.5), Vector3(60.0, 0.8, 0.0)],
	# On the bakery's walk (north), east along the walks past the butcher to the crossing and the saloon.
	"walk_n": [Vector3(-30.0, 2.6, -8.9), Vector3(40.0, 1.2, -6.5)],
	# On the jail's walk (south), west past the livery to the vacant lot and the wagonwright.
	"walk_s": [Vector3(14.0, 1.9, 8.9), Vector3(-80.0, 1.0, 6.0)],
	# The far end's south side: the house going up and its neighbours (houses_s), from the street.
	"far_end": [Vector3(70.0, 1.95, 1.0), Vector3(88.0, 0.6, 12.0)],
}
const FOV := 62.0

var out_dir := "build/main_street_renders"
var only: PackedStringArray = []
var hours: Array[float] = [12.0, 17.6]
var size := Vector2i(1280, 720)
var cpu := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--views="):
			only = a.substr(8).split(",")
		elif a.begins_with("--hours="):
			hours.clear()
			for h in a.substr(8).split(","):
				hours.append(float(h))
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a == "--cpu":
			cpu = true
		elif a.begins_with("--street="):
			_street = a.substr(9)
	_run.call_deferred()


var _street := ""
var _street_kept := ""
const STREET := "res://config/valley_street.json"


func _lay_street() -> void:
	if _street == "":
		return
	_street_kept = FileAccess.get_file_as_string(STREET)
	FileAccess.open(STREET, FileAccess.WRITE).store_string(FileAccess.get_file_as_string(_street))
	print("street dressing from %s" % _street)


func _put_back_street() -> void:
	if _street_kept != "":
		FileAccess.open(STREET, FileAccess.WRITE).store_string(_street_kept)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	load("res://src/world/valley_region.gd").from_args()
	_lay_street()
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
	for l in valley.find_children("*", "Label3D", true, false):
		l.visible = false
	var clock = valley.find_child("DayCycle", true, false)
	if clock:
		clock.set_physics_process(false)
	var dress = valley.get(&"street_dress")
	if dress:
		var s: Dictionary = dress.summary()
		print("street dressing: %d made %s; left out %d %s" % [s.made, s.by, s.skipped.size(), s.skipped])
	else:
		print("street dressing: none")
	var cam := Camera3D.new()
	cam.name = "StreetCamera"
	cam.far = 900.0
	cam.fov = FOV
	valley.add_child(cam)
	cam.current = true
	for i in 40:
		await physics_frame
	print(load("res://src/world/valley_region.gd").memory_line("loaded"))
	var vp_rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	var cpu_lines: PackedStringArray = []
	for h: float in hours:
		for v: String in VIEWS:
			if not only.is_empty() and not only.has(v):
				continue
			if clock:
				clock.set_time(h)
			_hide_notes(main)
			cam.global_position = VIEWS[v][0]
			cam.look_at(VIEWS[v][1], Vector3.UP)
			# Wait out the clock's re-blend of the look after the jump (~5 s).
			for i in 40:
				await process_frame
			await create_timer(5.0).timeout
			await load("res://src/render/room_light.gd").settle(self)
			for i in 8:
				await process_frame
			var tag := "%s_%s" % [v, ("noon" if h < 14.0 else "golden") if h in [12.0, 17.6] else str(h)]
			var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			if cpu:
				var ms: Array[float] = []
				for i in 30:
					await process_frame
					ms.append(RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu())
				ms.sort()
				var line := "%s: render CPU median %.2f ms here, %.2f at Sean's (x0.65); %d draws" % [tag, ms[15], ms[15] * 0.65, draws]
				print(line)
				cpu_lines.append(line)
			var path := "%s/%s.png" % [out_dir, tag]
			vp.get_texture().get_image().save_png(path)
			print("saved %s (%d draws)" % [path, draws])
			cpu_lines.append(load("res://src/world/valley_region.gd").memory_line(tag))
	FileAccess.open(out_dir + "/cpu.txt", FileAccess.WRITE).store_string("\n".join(cpu_lines) + "\n")
	_put_back_street()
	quit()


## The notebook's cue and watch line are the player's, not the picture's.
func _hide_notes(main: Node) -> void:
	var nb_script = load("res://src/player/notebook.gd")
	for n in main.find_children("*", "", true, false):
		if n.get_script() == nb_script and n.get(&"_layer") != null:
			n.get(&"_layer").visible = false
