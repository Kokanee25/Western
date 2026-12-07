extends SceneTree
## The prop factory's doctor batches in his rooms, in the game's own light (#788; docs/briefs/
## prop-factory.md, "Every prop is checked": judged beside the building it lives in). The game's main
## scene in the valley (its real look, exposure and grade) with the doctor built on his lot by
## ValleyWorld (#765) with his furniture and props as the game places them (#844: his spec's `dressing`,
## PropDressing; this lab only reads that placement), drawn from the views below at their hours.
## Untyped where it names game classes: -s scripts compile before autoloads.
##
##   xvfb-run -a godot --rendering-driver vulkan -s res://experiments/prop_lab/doctor/dress.gd -- \
##       --out=DIR [--batch=D1 | D1,D2,D3] [--views=surgery,sick_room] [--size=1280x720] [--counts]
##
## ~10 min a view under lavapipe; never two runs at once (~10 GB each). --counts prints the draws
## (the frame's) and the batch's triangles and batches, then quits.

## name -> [camera, look at (the building's space: y over the street edge's ground; the ground
## floor is at 0.95), fov, hour].
const VIEWS := {
	# The surgery from the doctor's side by the hall door (the doors' leaves are set aside), the table's
	# drawers toward us, the east windows beyond, by morning light.
	"surgery": [Vector3(3.6, 2.45, 4.3), Vector3(1.6, 1.25, 6.1), 66.0, 9.5],
	# The same at night: the reflector lamp lit on the instrument table.
	"surgery_night": [Vector3(3.6, 2.45, 4.3), Vector3(1.6, 1.25, 6.1), 66.0, 21.5],
	# The washstand and the instrument table, close.
	"wash": [Vector3(2.4, 2.3, 6.2), Vector3(3.75, 1.55, 7.6), 58.0, 10.0],
	"instruments": [Vector3(1.45, 2.25, 6.0), Vector3(0.42, 1.72, 5.25), 50.0, 10.0],
	# The sick room, its two cots, in the afternoon.
	"sick_room": [Vector3(3.85, 2.45, 11.2), Vector3(1.4, 1.2, 9.2), 66.0, 15.0],
	# D2 (#805): the dispensary from inside its door, its shelving and his counter under the high window.
	"dispensary": [Vector3(5.75, 2.6, 4.2), Vector3(7.85, 1.75, 7.55), 66.0, 10.0],
	# His counter as he works at it (make_up): the scales, the mortar, a few bottles.
	"counter": [Vector3(6.75, 2.5, 7.35), Vector3(8.15, 1.95, 6.55), 56.0, 10.0],
	# The shelving's bottles, close.
	"shelves": [Vector3(6.55, 2.55, 5.85), Vector3(6.55, 2.3, 7.95), 58.0, 10.0],
	# The front office: his roll-top and chair against its back wall, from the street door.
	"front_office": [Vector3(3.6, 2.5, 0.55), Vector3(1.2, 1.55, 3.4), 64.0, 10.0],
	# The desk, close: the pigeonholes, its curved sides, the drawers' pulls.
	"desk": [Vector3(2.05, 2.45, 1.95), Vector3(1.15, 1.75, 3.45), 56.0, 10.0],
	# D3 (#819): the hall's pegs, his coat and hat on them, from the front office's end, and close.
	# (the hall has no window: seen at dusk, its lamp lit)
	"hall": [Vector3(4.75, 2.5, 4.3), Vector3(4.35, 2.1, 8.2), 66.0, 18.0],
	"pegs": [Vector3(5.3, 2.3, 8.25), Vector3(4.12, 1.95, 8.2), 80.0, 18.0],
	# The sick room's far end: its washstand, the bedside chair, the spare blankets on the second cot
	# (#844: that cot along the back wall, clear of the room's doors).
	"sick_wash": [Vector3(3.3, 2.4, 9.0), Vector3(1.6, 1.4, 11.0), 62.0, 15.0],
	# The chamber pot under the first cot; the folded blankets, close.
	"pot": [Vector3(2.2, 1.75, 10.9), Vector3(1.0, 1.08, 10.0), 50.0, 9.0],  # (by the east window's morning light)
	"blankets": [Vector3(2.6, 2.25, 9.6), Vector3(3.5, 1.62, 10.85), 45.0, 15.0],
	# His bookcase beside the desk, close; the sitting room's books, table and chair.
	"bookcase": [Vector3(2.75, 2.45, 1.75), Vector3(2.75, 1.78, 3.6), 50.0, 10.0],
	"sitting_room": [Vector3(5.7, 2.5, 11.0), Vector3(6.9, 1.6, 9.0), 66.0, 15.0],
}
## The views a batch is judged in (all of them without --views).
## `--batch=D1,D2,D3` reports several; the views are the last one's.
const BATCH_VIEWS := {"D1": ["surgery", "surgery_night", "wash", "instruments", "sick_room"],
		"D2": ["dispensary", "counter", "shelves", "front_office", "desk"],
		"D3": ["hall", "pegs", "sick_room", "sick_wash", "pot", "blankets", "bookcase", "front_office", "sitting_room"]}

var out_dir := "build/doctor_props"
var batch := "D1"
var only: PackedStringArray = []
var size := Vector2i(1280, 720)
var counts := false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--batch="):
			batch = a.substr(8)
		elif a.begins_with("--views="):
			only = a.substr(8).split(",")
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a == "--counts":
			counts = true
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
	load("res://src/world/valley_region.gd").for_render("doctor", cams)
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
	var building: Node3D = valley.get(&"buildings").get("doctor")
	if building == null:
		push_error("no doctor's building in the valley (#778: valley.json's doctor lot needs its spec)")
		quit(1)
		return
	# The doors' leaves stand open into the rooms, across the views: set aside for the props' judge
	# (the building's, not a prop's; its own judge sees them).
	for m in building.get_members():
		if String(m.member_id).contains("/door_"):
			building.unbatch(m)
			m.visible = false
	# His furniture and props are the building's own (#844: doctor.json's `dressing`, placed by its
	# build as in the game); the batch's are judged.
	var placed := {}
	for b in batch.split(","):
		placed.merge((building.get(&"dressed") as Dictionary).get(b, {}))
	if placed.is_empty():
		push_error("no batch %s in the doctor's dressing" % batch)
		quit(1)
		return
	var clock = valley.find_child("DayCycle", true, false)
	if clock:
		clock.set_physics_process(false)
	var cam := Camera3D.new()
	cam.name = "PropCamera"
	cam.far = 900.0
	valley.add_child(cam)
	cam.current = true
	for i in 40:
		await physics_frame
	var report := []
	for k: String in placed:
		var p: Node3D = placed[k]
		var tris := 0
		for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh:
				tris += mi.mesh.get_faces().size() / 3
		var line := "%s: %s at %s, %d triangles" % [k, p.get(&"kit_id"), building.to_local(p.global_position).snapped(Vector3.ONE * 0.01), tris]
		if p.has_method(&"batch_count"):
			line += ", %d batches, %s" % [p.batch_count(), "standing" if not p.get(&"loose") else "LOOSE"]
		else:
			line += ", %s" % ("standing" if not p.get(&"loose") and not p.get(&"broken") else "LOOSE/BROKEN")
		report.append(line)
	print("\n".join(report))
	FileAccess.open(out_dir + "/placed.txt", FileAccess.WRITE).store_string("\n".join(report) + "\n")
	for v: String in VIEWS:
		if not only.is_empty() and not only.has(v):
			continue
		var last := batch.get_slice(",", batch.get_slice_count(",") - 1)
		if only.is_empty() and BATCH_VIEWS.has(last) and not (BATCH_VIEWS[last] as Array).has(v):
			continue
		var view: Array = VIEWS[v]
		if clock:
			clock.set_time(float(view[3]))
		cam.global_position = building.to_global(view[0])
		cam.look_at(building.to_global(view[1]), Vector3.UP)
		cam.fov = float(view[2])
		for i in 40:
			await process_frame
		await create_timer(5.0).timeout
		# The lamps' bounces cast (RoomLight: a few a tick, the valley's in one queue, #1615).
		await load("res://src/render/room_light.gd").settle(self)
		for i in 8:
			await process_frame
		if counts:
			var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			print("%s: %d draw calls in the frame" % [v, draws])
			continue
		print("%s: %d draw calls in the frame" % [v, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		var path := "%s/%s.png" % [out_dir, v]
		vp.get_texture().get_image().save_png(path)
		print("saved %s" % path)
	quit()
