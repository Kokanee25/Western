extends SceneTree
## The hotel's extras (#2178) in the valley's hotel, by day (11) and lamplight (21): the game's main scene with only the hotel's part of
## the valley built (ValleyRegion), its dressing's `waiting` list laid by the game's own PropDressing at its places, and with
## `--extra=DIR` part A's pieces (the tables, sideboards, beds the extras stand on: #2178 part A, not in the kit yet) drawn as plain
## models from ChatGPT's folders (DIR/hotel_dayN/<id>/<id>.glb), so each room reads whole. Untyped where it names game classes.
##
##   xvfb-run -a godot --path . --rendering-driver vulkan -s res://experiments/prop_lab/hotel_extras/render.gd -- \
##       --out=DIR --region=hotel,15 [--views=a,b] [--day|--night] [--size=1280x720] [--extra=DIR]
## `--built`: only what the hotel's spec builds, none of the waiting list (all of it wants over 9 GB: run it with nothing else going).
## (~20 min to build under lavapipe, then ~1.5 min a view; 15 m of town is all an indoor view needs.)

const UP := 4.865
const G := 0.75
## name -> [camera, look at (building space, y from the building's 0), fov].
const VIEWS := {
	"mantel": [Vector3(4.3, G + 1.6, 4.4), Vector3(0.3, G + 0.75, 5.7), 58.0],
	"mantel_close": [Vector3(1.7, G + 1.55, 5.2), Vector3(0.25, G + 1.1, 5.65), 60.0],
	"piano": [Vector3(5.3, G + 1.6, 5.2), Vector3(1.9, G + 0.6, 7.8), 55.0],
	"palm_tea": [Vector3(4.0, G + 1.6, 6.4), Vector3(6.4, G + 0.8, 1.6), 62.0],
	"lobby": [Vector3(13.6, G + 1.65, 1.6), Vector3(10.6, G + 0.8, 6.8), 62.0],
	"desk_wall": [Vector3(13.2, G + 1.65, 6.6), Vector3(17.6, G + 1.4, 4.0), 60.0],
	"tariff": [Vector3(15.7, G + 1.6, 6.3), Vector3(17.6, G + 1.65, 4.9), 60.0],
	"dining": [Vector3(0.7, G + 1.75, 9.1), Vector3(6.4, G + 0.6, 12.8), 68.0],
	"table_close": [Vector3(3.9, G + 1.45, 9.6), Vector3(2.3, G + 0.8, 10.55), 58.0],
	"china": [Vector3(6.9, G + 1.6, 12.1), Vector3(9.6, G + 1.05, 13.1), 60.0],
	"stair": [Vector3(13.41, G + 1.65, 5.4), Vector3(13.41, G + 1.3, 10.5), 62.0],
	"tall_clock": [Vector3(12.0, G + 1.6, 10.0), Vector3(9.9, G + 1.2, 11.5), 62.0],
	"suite_window": [Vector3(12.6, UP + 1.65, 5.4), Vector3(13.7, UP + 1.3, 0.3), 66.0],
	"suite_bed": [Vector3(8.6, UP + 1.7, 2.0), Vector3(10.0, UP + 0.6, 5.6), 66.0],
	"suite_wash": [Vector3(10.8, UP + 1.65, 3.6), Vector3(9.2, UP + 0.9, 0.6), 66.0],
	"bath": [Vector3(12.2, UP + 1.7, 22.0), Vector3(11.4, UP + 0.3, 19.4), 68.0],
	# Days 30 to 61.
	"pigeonholes": [Vector3(15.0, G + 1.65, 6.4), Vector3(17.5, G + 0.75, 7.1), 58.0],
	"desk_rules": [Vector3(12.3, G + 1.65, 1.9), Vector3(14.6, G + 1.5, 1.8), 60.0],
	"office": [Vector3(15.0, G + 1.65, 2.7), Vector3(16.6, G + 0.5, 0.7), 78.0],
	"camera": [Vector3(5.2, G + 1.6, 4.3), Vector3(7.6, G + 0.9, 1.8), 62.0],
	"bar_top": [Vector3(20.9, G + 1.75, 3.4), Vector3(22.2, G + 1.05, 3.5), 64.0],
	"wagon": [Vector3(6.0, G + 1.6, 10.6), Vector3(7.95, G + 0.6, 8.9), 60.0],
	"kitchen": [Vector3(4.6, G + 1.65, 21.6), Vector3(2.9, G + 0.7, 18.6), 66.0],
	"scullery": [Vector3(0.8, G + 1.6, 15.7), Vector3(1.9, G + 0.4, 17.9), 74.0],
	"back_hall": [Vector3(10.4, G + 1.65, 20.2), Vector3(12.1, G + 0.5, 21.9), 76.0],
	"claim_map": [Vector3(14.3, UP + 1.65, 3.6), Vector3(11.7, UP + 1.5, 4.6), 58.0],
	"spy_holes": [Vector3(13.4, UP + 1.65, 8.2), Vector3(13.45, UP + 1.45, 6.2), 74.0],
	"room_6": [Vector3(22.9, UP + 1.65, 12.4), Vector3(21.9, UP + 0.4, 9.4), 78.0],
	"linen_cart": [Vector3(10.4, UP + 1.65, 19.6), Vector3(11.3, UP + 0.3, 22.0), 66.0],
	"wine_rack": [Vector3(13.6, -0.35, 12.2), Vector3(15.0, -1.4, 14.5), 62.0],
	# The fixes.
	"sign": [Vector3(13.9, G + 1.4, -4.2), Vector3(13.41, G + 2.6, 0.0), 58.0],
	"bar_fixes": [Vector3(21.3, G + 1.7, 2.9), Vector3(22.2, G + 1.08, 2.0), 52.0],
	"portiere": [Vector3(5.8, G + 1.6, 5.9), Vector3(9.0, G + 1.4, 5.0), 62.0],
	"block": [Vector3(5.0, G + 1.6, 22.0), Vector3(6.8, G + 0.35, 21.5), 66.0],
	"mallard": [Vector3(3.6, G + 1.6, 20.6), Vector3(3.1, G + 1.4, 18.4), 54.0],
	"cook": [Vector3(9.3, G + 1.65, 21.6), Vector3(7.2, G + 1.1, 20.9), 80.0],
	"store": [Vector3(9.2, G + 1.6, 16.8), Vector3(7.6, G + 0.2, 18.4), 60.0],
	"trunk_4": [Vector3(5.4, UP + 1.6, 4.3), Vector3(5.2, UP + 0.5, 3.0), 54.0],
	"cot": [Vector3(22.1, UP + 1.65, 11.2), Vector3(23.6, UP + 0.4, 12.6), 66.0],
	"trunk_6": [Vector3(22.3, UP + 1.5, 11.2), Vector3(21.2, UP + 0.55, 11.2), 54.0],
	"trolley": [Vector3(18.6, UP + 1.6, 10.8), Vector3(19.7, UP + 0.4, 11.6), 58.0],
	"bedside": [Vector3(8.75, UP + 1.45, 4.7), Vector3(8.75, UP + 0.88, 5.75), 50.0],
	"porch": [Vector3(10.6, G + 1.6, -2.1), Vector3(12.8, G + 1.0, 0.0), 66.0],
}
## Part A's pieces: [id, day folder, x, y over the ground floor, z, facing].
const EXTRA := [
	["dining_table_6", 2.3, 0.0, 10.5, 0.0], ["dining_table_6", 4.95, 0.0, 10.5, 0.0], ["dining_table_6", 7.6, 0.0, 10.5, 0.0],
	["dining_table_6", 2.3, 0.0, 13.3, 0.0], ["dining_table_6", 4.95, 0.0, 13.3, 0.0], ["dining_table_6", 7.6, 0.0, 13.3, 0.0],
	["sideboard", 0.39, 0.0, 11.9, 90.0], ["sideboard", 9.41, 0.0, 12.0, 270.0],
	["centre_table_marble", 4.59, 0.0, 4.31, 0.0], ["parlour_armchair", 3.5, 0.0, 3.6, 60.0], ["parlour_armchair", 5.7, 0.0, 3.6, 300.0],
	["hotel_desk", 15.0, 0.0, 4.2, 90.0], ["hotel_register", 14.95, 1.07, 4.6, 90.0], ["key_board", 15.1, 1.75, 3.06, 0.0],
	["centre_table_marble", 13.3, 4.115, 3.0, 0.0], ["writing_table", 14.8, 4.115, 3.0, 270.0],
	# Hung where the plan has them, lit (CHANDELIER): the rooms' own light, so lamplight can be judged.
	["chandelier_4", 13.41, 2.35, 4.32, 0.0], ["chandelier_4", 4.59, 2.35, 4.31, 0.0], ["chandelier_4", 4.95, 2.35, 10.5, 0.0], ["chandelier_4", 4.95, 2.35, 13.3, 0.0],
	["carved_bedstead", 9.7, 4.115, 4.93, 180.0], ["marble_dresser", 8.26, 4.115, 3.0, 90.0], ["marble_washstand", 10.06, 4.115, 0.36, 0.0],
]

## Two of a chandelier's four flames as lights (x, y, z in it), and each one's strength.
const CHANDELIER := [Vector3(0.31, 0.5, 0.0), Vector3(-0.31, 0.5, 0.0)]
const CHANDELIER_ENERGY := 1.0

var out_dir := "build/hotel_extras"
var only: PackedStringArray = []
var hours := [11.0, 20.0]  # (the dining room's lamp goes out at nine)
var size := Vector2i(1280, 720)
var built_only := false
var extra_dir := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--views="):
			only = a.substr(8).split(",")
		elif a == "--day":
			hours = [11.0]
		elif a == "--night":
			hours = [20.0]
		elif a == "--built":
			built_only = true
		elif a.begins_with("--extra="):
			extra_dir = a.substr(8)
		elif a.begins_with("--size="):
			var p := a.substr(7).split("x")
			size = Vector2i(int(p[0]), int(p[1]))
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	var names := VIEWS.keys().filter(func(v: String) -> bool: return only.is_empty() or only.has(v))
	load("res://src/world/valley_region.gd").for_render("hotel", names.map(func(v: String) -> Vector3: return VIEWS[v][0]))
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
	var hotel: Node3D = valley.get(&"buildings").get("hotel")
	if hotel == null:
		push_error("no hotel in the valley")
		quit(1)
		return
	for m in hotel.get_members():
		if String(m.member_id).contains("/door_"):
			hotel.unbatch(m)
			m.visible = false
	for l in valley.find_children("*", "Label3D", true, false):
		l.visible = false
	# The notebook's cue is the screen's, not the room's.
	for n in root.find_children("*", "", true, false):
		if n.has_method(&"cue_text"):
			n.set_process(false)
			for l in n.find_children("*", "CanvasItem", true, false):
				l.visible = false
	var clock = valley.find_child("DayCycle", true, false)
	if clock:
		clock.set_physics_process(false)
	var room: Node3D = hotel.get(&"_furnish")
	var placed := {}
	if extra_dir != "":
		for e: Array in EXTRA:
			_plain(room, e, float(hotel.get(&"floor_top")))
	var waiting: Dictionary = {} if built_only else JSON.parse_string(FileAccess.get_file_as_string("res://experiments/building_lab/hotel/dressing.json")).get("waiting", {})
	for k: String in waiting:
		if waiting[k] is Array:
			placed.merge(load("res://src/props/prop_dressing.gd").place(room, waiting[k], float(hotel.get(&"floor_top")), "extras"))
	var cam := Camera3D.new()
	cam.far = 900.0
	valley.add_child(cam)
	cam.current = true
	for i in 60:
		await physics_frame
	var fell := placed.keys().filter(func(k: String) -> bool: return bool(placed[k].get(&"loose")))
	print("placed %d extras; loose: %s" % [placed.size(), fell])
	for hour: float in hours:
		if clock:
			clock.set_time(hour)
		for i in 40:
			await process_frame
		await create_timer(4.0).timeout
		await load("res://src/render/room_light.gd").settle(self)
		for v: String in names:
			cam.global_position = hotel.to_global(VIEWS[v][0])
			cam.look_at(hotel.to_global(VIEWS[v][1]), Vector3.UP)
			cam.fov = float(VIEWS[v][2])
			for i in 8:
				await process_frame
			var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var path := "%s/%s_%s.png" % [out_dir, v, "day" if hour < 18.0 else "night"]
			vp.get_texture().get_image().save_png(path)
			print("saved %s (%d draws)" % [path, draws])
	quit()


## One of part A's pieces as ChatGPT delivered it (its embedded maps), standing in for the kit prop it will be.
func _plain(room: Node3D, e: Array, floor_y: float) -> void:
	var at := ""
	for d in range(1, 11):
		var p := "%s/hotel_day%d/%s/%s.glb" % [extra_dir, d, e[0], e[0]]
		if FileAccess.file_exists(p):
			at = p
	if at == "":
		push_warning("no %s in %s" % [e[0], extra_dir])
		return
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(at, state) != OK:
		return
	var n: Node3D = doc.generate_scene(state)
	n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[4]))), Vector3(e[1], floor_y + float(e[2]), e[3]))
	room.add_child(n)
	if e[0] == "chandelier_4":
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var glass := String(m.name)
			if glass.begins_with("globe") or glass.begins_with("chimney") or glass.begins_with("prism"):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for p: Vector3 in CHANDELIER:
			var lamp: Node3D = load("res://src/world/oil_lamp.gd").new()
			lamp.show_mesh = false
			lamp.lit_from_hour = 16
			lamp.lit_until_hour = 24
			lamp.energy = CHANDELIER_ENERGY
			lamp.light_range = 8.0
			lamp.position = p
			n.add_child(lamp)
		return
	# Something for the small things to stand on: a box as high as the piece.
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b := m.get_aabb()
		lo = lo.min(m.position + b.position)
		hi = hi.max(m.position + b.end)
	var top: float = {"sideboard": 0.93, "marble_dresser": 0.8515, "marble_washstand": 0.746, "carved_bedstead": 0.588}.get(e[0], hi.y)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(hi.x - lo.x, top, hi.z - lo.z)
	cs.shape = box
	cs.position = Vector3((hi.x + lo.x) * 0.5, top * 0.5, (hi.z + lo.z) * 0.5)
	body.add_child(cs)
	n.add_child(body)
