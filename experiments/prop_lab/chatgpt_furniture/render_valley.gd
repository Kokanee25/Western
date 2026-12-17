extends SceneTree
## ChatGPT's chair and card table beside ours in saloon B, in the valley (#1940; README.md here): the
## game's main scene (the real look), saloon B as the valley builds it, and one ChatGPT set (its square
## table and four of its chairs, placed as BuildingFurnishing places ours: the table turned 15 degrees,
## the chairs 0.85 m out round it) put on the bar room's floor beside our card table 16 at (6.0, 2.9),
## in the front room between it and the corner doors. Drawn by day and by lamplight, ours beside theirs:
## from 3 m and 10 m, each close (1 m), theirs with its normal map off (`_flat`), and both after a square
## shot and a grazing one into a board (`broken_*`, drawn last). Saloon B's render_frame.gd's load and
## light, for these views.
##
##   xvfb-run -a godot --path . --rendering-driver vulkan -s res://experiments/prop_lab/chatgpt_furniture/render_valley.gd -- \
##       --out=DIR [--views=a,b] [--night] [--day] [--size=1280x720] [--cpu] [--set=v4]
##
## --day / --night: only the day's (15.5) or the lamplight's (21.5) views. --cpu: no pictures; each view's
## render CPU and draws, ours alone and then theirs alone (the other set hidden). --set=v4: the oiled set
## after the fix note (chair v3, table v4) in theirs' place.
## Untyped where it names game classes: -s scripts compile before autoloads.

## Saloon B's space (x from its east corner, z back from Main Street, the floor at 0.95).
const OURS := Vector3(6.0, 0.95, 2.9)
const THEIRS := Vector3(8.7, 0.95, 2.5)
const MID := Vector3(7.35, 1.35, 2.7)
## name -> [camera, look at]; each drawn at both hours unless the name says.
const VIEWS := {
	# Both sets from ~3 m, from the front windows into the room (the stove's behind them).
	"pair_3m": [Vector3(7.35, 2.35, 0.5), Vector3(7.35, 1.2, 3.1)],
	# Further off, from ~10 m: not found. Inside, the stage's drop, the stair, the gallery and the posts hide
	# the front room from past ~5 m (tried: the bar's far end, the gallery's corner, the back by the piano);
	# from Main Street through the windows the run never finished (nor a GPU job at the bar's far end).
	"pair_far": [Vector3(6.6, 2.35, -8.5), Vector3(7.35, 1.2, 2.7)],
	# Each at 1 m, the same angle: the near chair, the table's corner and top.
	"close_ours": [OURS + Vector3(0.75, 1.0, -0.55), OURS + Vector3(0.0, 0.62, 0.15)],
	"close_theirs": [THEIRS + Vector3(0.75, 1.0, -0.55), THEIRS + Vector3(0.0, 0.62, 0.15)],
	# Theirs at 1 m with its normal map off (PropModels.pbr reads it since #1940): what it adds.
	"close_theirs_flat": [THEIRS + Vector3(0.75, 1.0, -0.55), THEIRS + Vector3(0.0, 0.62, 0.15)],
	# A chair each, its back and seat, 0.8 m.
	"chair_ours": [OURS + Vector3(-0.95, 1.25, 0.95), OURS + Vector3(-0.6, 0.75, 0.55)],
	"chair_theirs": [THEIRS + Vector3(-0.95, 1.25, 0.95), THEIRS + Vector3(-0.6, 0.75, 0.55)],
	# After a square shot and a grazing one into a board of each table: from above, 1 m.
	"broken_ours": [OURS + Vector3(0.35, 1.75, 0.4), OURS + Vector3(0.0, 0.79, 0.0)],
	"broken_theirs": [THEIRS + Vector3(0.35, 1.75, 0.4), THEIRS + Vector3(0.0, 0.79, 0.0)],
}
const DAY := 15.5
const NIGHT := 21.5

var out_dir := "build/chatgpt_furniture"
var only: PackedStringArray = []
var hours := [DAY, NIGHT]
var size := Vector2i(1280, 720)
var cpu := false
var ours: Array = []
var chair_id := &"saloon_chair_v2"
var table_id := &"saloon_table_v3"
var theirs: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--views="):
			only = a.substr(8).split(",")
		elif a == "--day":
			hours = [DAY]
		elif a == "--night":
			hours = [NIGHT]
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
		elif a == "--cpu":
			cpu = true
		elif a == "--set=v4":
			chair_id = &"saloon_chair_v3"
			table_id = &"saloon_table_v4"
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	var cams := []
	for v: String in VIEWS:
		cams.append(VIEWS[v][0])
	load("res://src/world/valley_region.gd").for_render("saloon", cams)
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
	var b: Node3D = valley.get(&"buildings").get("saloon")
	if b == null:
		push_error("no saloon built in the valley")
		quit(1)
		return
	for n in valley.find_children("L_*", "Label3D", true, false) + valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	for n in vp.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var clock = valley.find_child("DayCycle", true, false)
	if clock:
		clock.set_physics_process(false)
	# Ours: card table 16 and its four chairs, as the valley built them.
	for n in b.find_children("*", "Node3D", true, false):
		if n.get(&"kit_id") in [&"card_table", &"chair"] and b.to_local(n.global_position).distance_to(OURS) < 1.3:
			ours.append(n)
	# Theirs, beside it.
	var furnish: Node3D = b.get(&"_furnish")
	theirs.append(_spawn(furnish, b, table_id, THEIRS, 15.0))
	for k in 4:
		var a := deg_to_rad(15.0 + 90.0 * k)
		var off := Vector3(sin(a), 0.0, cos(a)) * 0.85
		theirs.append(_spawn(furnish, b, chair_id, THEIRS + off, rad_to_deg(atan2(-off.x, -off.z))))
	var cam := Camera3D.new()
	cam.name = "FrameCamera"
	cam.far = 900.0
	cam.fov = 60.0
	valley.add_child(cam)
	cam.current = true
	for i in 60:
		await physics_frame
	print("ours: %s; theirs: %s" % [ours.map(func(n): return n.name), theirs.map(func(n): return n.name)])
	var vp_rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	var lines: PackedStringArray = []
	var broke := false
	for hour: float in hours:
		for v: String in VIEWS:
			if not only.is_empty() and not only.has(v):
				continue
			if v.begins_with("broken") and not broke:
				broke = true
				await _break(b, valley)
			_flat(v.ends_with("_flat"))
			if clock:
				clock.set_time(hour)
			cam.global_position = b.to_global(VIEWS[v][0])
			cam.look_at(b.to_global(VIEWS[v][1]), Vector3.UP)
			for i in 14:
				await process_frame
			await create_timer(5.0).timeout
			await load("res://src/render/room_light.gd").settle(self)
			for i in 4:
				await process_frame
			var tag := "%s_%s" % [v, "day" if hour == DAY else "night"]
			if cpu:
				for which: String in ["both", "ours", "theirs"]:
					_show(which)
					for i in 4:
						await process_frame
					var ms: Array[float] = []
					for i in 20:
						await process_frame
						ms.append(RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu())
					ms.sort()
					var draws: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
					var line := "%s %s: render CPU median %.2f ms here (%.2f at Sean's, x0.65), %d draws, %d objects" % [tag, which, ms[10], ms[10] * 0.65, draws,
							RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)]
					print("RESULT " + line)
					lines.append(line)
				_show("both")
				continue
			var path := "%s/%s.png" % [out_dir, tag]
			vp.get_texture().get_image().save_png(path)
			print("RESULT saved %s (%d draws)" % [path, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	if cpu:
		FileAccess.open(out_dir + "/cpu.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	_flat(false)
	quit()


func _spawn(furnish: Node3D, b: Node3D, id: StringName, at: Vector3, yaw: float) -> Node3D:
	var p = load("res://src/props/prop_kit.gd").spawn(id, StringName("chatgpt_%s_%d" % [id, theirs.size()]))
	p.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	furnish.add_child(p)
	return p


## Theirs with its normal maps off (or back on).
func _flat(on: bool) -> void:
	var PM = load("res://src/props/prop_models.gd")
	for m in [String(chair_id), String(table_id)]:
		PM.pbr(m).normal_enabled = not on and PM.pbr(m).normal_texture != null


func _show(which: String) -> void:
	for n in ours:
		n.visible = which != "theirs"
	for n in theirs:
		n.visible = which != "ours"


## A square shot down into a board of each table and a grazing one along another's grain.
func _break(b: Node3D, valley: Node3D) -> void:
	var ballistics = valley.find_child("Ballistics", true, false)
	var t: Resource = load("res://config/revolver.tres")
	var WF = load("res://src/structures/wood_fracture.gd")
	var DT = load("res://src/structures/dress_tear.gd")
	for pair: Array in [[ours, "top_r1", "top_c"], [theirs, "plank_2", "plank_3"]]:
		var table = pair[0].filter(func(n): return n.get(&"kit_id") in [&"card_table", table_id])[0]
		var square = _member(table, pair[1])
		var graze = _member(table, pair[2])
		var top: float = square.global_position.y + square.size.y * 0.5
		# (a little along its length, off the middle: a round top's boards run along z, theirs along x)
		var c: Vector3 = square.global_position + (square.global_basis.x if square.size.x >= square.size.z else square.global_basis.z) * 0.12
		ballistics.fire(c + Vector3(0.05, 1.2, 0.0), Vector3(-0.05, -1.2, 0.0).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)
		# Along its grain (its box's long axis), just over its top, a few degrees down.
		var g: Vector3 = graze.global_position
		var along: Vector3 = (graze.global_basis * Vector3(1, 0, 0) if graze.size.x >= graze.size.z else graze.global_basis * Vector3(0, 0, 1)).normalized()
		# (from inside the ring of chairs: they sit on the table's axes, and from further the ball met a crest)
		var from: Vector3 = g - along * 0.7 + Vector3(0, 0.1 + (top - g.y), 0)
		var to: Vector3 = g + along * 0.1 + Vector3(0, top - g.y - 0.004, 0)
		ballistics.fire(from, (to - from).normalized(), t.muzzle_velocity, t.bullet_mass, t.bullet_diameter)
		for i in 8:
			await physics_frame
		print("RESULT %s: square %s holes %d carved %s; grazed %s split %s torn %s" % [table.name, pair[1], square.holes.size(), square.voxels != null,
				pair[2], WF.split_at(graze) > -INF, DT.torn(graze)])
	WF.finish()
	DT.finish()
	for i in 10:
		await physics_frame


func _member(p: Node, id: String) -> Object:
	for m in p.get_members():
		if String(m.member_id).get_slice("/", 1) == id:
			return m
	return null
