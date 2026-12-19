extends SceneTree
## ChatGPT's barber & bathhouse set in the valley (#2047; README.md here): the game's main scene (the real
## look), and on lot 13 (the barber's, empty in the valley: its grey block taken out) a bare room the
## building's size (6.1 x 12.2 m, walls 3 m, ceiling boards, open at the front as a stage set; lit inside
## by the game's own interior probe, FalseFrontBuilding's InteriorAmbient numbers; the walls and floor framing boards), dressed from the barber's plan (docs/briefs/buildings/barber-plan.md): what
## passed the review as kit props (PropKit) at the plan's places, the kit's own pieces the plan names
## (waiting chairs, bench, stove, spittoons) and, with `--extra=DIR`, any piece still sent back to ChatGPT
## drawn as a plain model from its GLB (DIR: ChatGPT's folder; none since the fix batch, #2055, brought
## the chairs, cases, mug case and washstand in as kits), so the set reads whole. The bath
## rooms' things (tub, heater, tank) stand at the plan's places behind the shop, no partitions.
## By day (15.5) and lamplight (21.5: the plan's three lamps as warm omni lights, its hanging lamp
## 2.4 m up over the shop's middle and two reflector lamps on the alley wall).
##
##   xvfb-run -a godot --path . --rendering-driver vulkan -s res://experiments/prop_lab/barber_bathhouse/render_valley.gd -- \
##       --out=DIR [--views=a,b] [--day] [--night] [--size=1280x720] [--extra=DIR] [--bare-room]
##
## Since #2049 built the barber's on lot 13 (config/buildings/barber.json), the render is in that building
## (#2062): the shop's six pieces at its `dressing.waiting` places (the cases on its west wall at x 5.8; the
## mug case hung at IN_BUILDING_MUG_Y: its waiting entry has it on the floor), the small things on the
## cases' marble, the heater where the building places it; IN_BUILDING_VIEWS. `--bare-room`: the lab's own
## room and PLACED as before (now inside the building's walls: the mug case's back behind their lining).
##
## Untyped where it names game classes: -s scripts compile before autoloads.

const LOT := "barber"
## Building space: x east along the front from the lot's west edge, z back from the front; facing in
## degrees, 0 toward the street, 90 east (the plan's).
const PLACED := [
	# [kit id, x, z, facing, height above the floor]
	["barber_pole", 0.4, -0.6, 0.0, 0.0],
	# The fix batch (#2055): the chairs, their cases, the mug case (hung by its back on the west wall) and
	# the washstand, kit props now.
	["barber_chair", 1.35, 1.8, 270.0, 0.0], ["barber_chair", 1.35, 3.95, 270.0, 0.0],
	["dressing_case", 0.29, 1.8, 90.0, 0.0], ["dressing_case", 0.29, 3.95, 90.0, 0.0],
	["mug_case", 0.0, 5.4, 90.0, 1.4], ["barber_washstand", 0.36, 6.6, 90.0, 0.0],
	["chair", 5.6, 1.6, 270.0, 0.0], ["chair", 5.6, 2.3, 270.0, 0.0], ["chair", 5.6, 3.0, 270.0, 0.0],
	["wall_bench", 5.75, 5.3, 270.0, 0.0],
	["box_stove", 4.2, 4.6, 0.0, 0.0],
	["spittoon", 2.1, 1.3, 0.0, 0.0], ["spittoon", 2.1, 3.45, 0.0, 0.0], ["spittoon", 5.1, 3.4, 0.0, 0.0],
	["barber_prices", 5.98, 0.9, 270.0, 1.55],
	["barber_clock", 3.0, 7.3, 180.0, 2.1],
	["mountain_print", 5.98, 2.3, 270.0, 1.75],
	["mule_print", 5.98, 4.2, 270.0, 1.7],
	["railway_photo", 1.6, 7.3, 180.0, 1.75],
	["river_bather", 4.6, 7.3, 180.0, 1.7],
	["bath_tub", 1.32, 9.5, 0.0, 0.0],
	["bath_heater", 2.6, 10.9, 0.0, 0.0],
	["cold_water_tank", 0.75, 11.4, 0.0, 0.0],
	# On the first case's marble (0.8615 m) and the floor by the chairs.
	["hone", 0.42, 1.55, 90.0, 0.87], ["razor", 0.45, 1.95, 80.0, 0.87], ["razor", 0.45, 4.1, 100.0, 0.87],
	["shaving_mug", 0.45, 2.2, 60.0, 0.87], ["shaving_mug", 0.45, 3.7, 120.0, 0.87],
	["strop", 0.45, 4.3, 90.0, 0.87],
]
## ChatGPT's pieces still sent back (`--extra`, none since #2055): [folder, x, z, facing, height].
const EXTRA := []
## Lamps: [x, z, height, energy, range].
const LAMPS := [[2.9, 3.6, 2.4, 1.4, 7.0], [0.3, 1.7, 1.75, 1.0, 5.0], [0.3, 3.5, 1.75, 1.0, 5.0], [1.3, 8.4, 1.8, 0.8, 4.0], [2.6, 10.2, 1.7, 0.9, 5.0]]
## name -> [camera, look at] (building space, y above the floor).
const VIEWS := {
	"shop_wide": [Vector3(4.6, 1.7, -1.6), Vector3(2.2, 1.0, 4.0)],
	"stations": [Vector3(3.2, 1.6, 2.9), Vector3(0.4, 1.1, 2.9)],
	"case_close": [Vector3(1.25, 1.45, 2.4), Vector3(0.4, 0.9, 1.9)],
	"mugs_wash": [Vector3(2.7, 1.6, 4.0), Vector3(0.2, 1.1, 6.0)],
	"waiting_wall": [Vector3(2.4, 1.6, 2.0), Vector3(5.9, 1.5, 3.2)],
	"back_wall": [Vector3(3.0, 1.6, 4.2), Vector3(3.0, 1.7, 7.3)],
	"bath": [Vector3(4.6, 1.8, 8.0), Vector3(1.3, 0.6, 10.3)],
	"pole_street": [Vector3(-2.5, 1.7, -7.0), Vector3(0.4, 1.4, -0.6)],
}
## The building's space (#2062): the plan mirrored (x 6.1 - x, facing 360 - facing), as its waiting list is.
const IN_BUILDING_VIEWS := {
	"stations": [Vector3(2.9, 1.6, 2.9), Vector3(5.7, 1.1, 2.9)],
	"case_close": [Vector3(4.85, 1.45, 2.4), Vector3(5.7, 0.9, 1.9)],
	"mugs_wash": [Vector3(3.6, 1.6, 4.4), Vector3(5.9, 1.1, 6.0)],
	"heater": [Vector3(5.4, 1.6, 10.15), Vector3(2.9, 0.9, 11.7)],
	# (#2071) The first chair from its front-left, between it and its case: the arms' fronts and the seat's edge.
	"chair_front": [Vector3(5.45, 1.35, 0.75), Vector3(4.75, 0.6, 1.8)],
	# (#2071) Low: the first chair's footstool from its front (its brass step under the plush pad) and the boiler's
	# underside (its soot).
	"footstool_low": [Vector3(5.55, 0.55, 2.35), Vector3(5.05, 0.15, 1.8)],
	"boiler_low": [Vector3(4.6, 0.5, 10.3), Vector3(2.9, 1.0, 11.6)],
	# (#2077) Close on the first chair's front: the arms' fronts, the seat's edge and the footstool's brass top.
	"chair_close": [Vector3(5.5, 1.15, 1.45), Vector3(4.85, 0.5, 1.85)],
}
const IN_BUILDING_MUG_Y := 1.4
## On the cases' marble (0.8615 m over the floor), the plan's, mirrored.
const IN_BUILDING_SMALL := [
	{"id": "hone_1", "kit": "hone", "at": [5.68, 0.87, 1.55], "facing": 270},
	{"id": "razor_1", "kit": "razor", "at": [5.65, 0.87, 1.95], "facing": 280},
	{"id": "razor_2", "kit": "razor", "at": [5.65, 0.87, 4.1], "facing": 260},
	{"id": "mug_1", "kit": "shaving_mug", "at": [5.65, 0.87, 2.2], "facing": 300},
	{"id": "mug_2", "kit": "shaving_mug", "at": [5.65, 0.87, 3.7], "facing": 240},
	{"id": "strop_1", "kit": "strop", "at": [5.65, 0.87, 4.3], "facing": 270},
]
const DAY := 15.5
const NIGHT := 21.5
const W := 6.1
const D := 12.19
const H := 3.0

var out_dir := "build/barber_valley"
var only: PackedStringArray = []
var hours := [DAY, NIGHT]
var size := Vector2i(1280, 720)
var extra_dir := ""
var origin := Vector3.ZERO  # the building's front-west corner, the floor's height
var lamps: Array = []
var bare_room := false  # `--bare-room`: the lab's own room (before #2049's building)
var building: Node3D = null
var roof := true  # `--no-roof`: open to the sky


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
		elif a == "--bare-room":
			bare_room = true
		elif a == "--no-roof":
			roof = false
		elif a.begins_with("--extra="):
			extra_dir = a.substr(8)
	_run.call_deferred()


## Building space to the world's: the lot's x0 east, z back from the street (north: -z).
func _w(x: float, y: float, z: float) -> Vector3:
	if building:
		return building.get(&"_furnish").to_global(Vector3(x, float(building.get(&"floor_top")) + y, z))
	return origin + Vector3(x, y, -z)


## The world yaw for the plan's facing (0: toward the street, +z world; 90: east).
func _yaw(facing: float) -> float:
	return deg_to_rad(facing)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	# The lot and its neighbours only (the street's other side for the light; the hills are drawn anyway).
	var VR = load("res://src/world/valley_region.gd")
	if not VR.from_args():
		VR.set_from("%s,22" % LOT)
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
	for n in valley.find_children("L_*", "Label3D", true, false) + valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	for n in vp.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var clock = valley.find_child("DayCycle", true, false)
	if clock:
		clock.set_physics_process(false)
	var layout = load("res://src/world/valley_layout.gd").main()
	var markers = valley.get(&"markers")
	var town = markers.get(&"town") if markers else null
	var walk: Vector3 = load("res://src/people/folk_roster.gd").point_of_lot(layout, town, LOT, 3.0, -1.0)
	origin = Vector3(float(layout.lot(LOT).x0), walk.y, -float((layout.town().get("main_street", {}) as Dictionary).get("width_between_fronts", 20.1)) * 0.5)
	# The floor on its sills over the highest ground under the building (the lot rises from the walk).
	var top := walk.y
	for i in 7:
		for j in 13:
			var gx := origin.x + W * i / 6.0
			var gz := origin.z - D * j / 12.0
			top = maxf(top, maxf(float(markers.call(&"ground", gx, gz)), load("res://src/world/ground.gd").height_in(self, gx, gz)))
	origin.y = top + 0.3
	print("RESULT the walk at %.2f, the ground's highest under the room %.2f" % [walk.y, top])
	print("RESULT the room's front-west corner at %s" % origin)
	if not bare_room:
		await _in_building(valley)
		return
	var room := Node3D.new()
	room.name = "BarberRoom"
	valley.add_child(room)
	_build_room(room)
	await physics_frame
	for row: Array in PLACED:
		_spawn(room, StringName(row[0]), row[1], row[2], row[3], row[4])
	if extra_dir != "":
		for row: Array in EXTRA:
			_extra(room, String(row[0]), row[1], row[2], row[3], row[4])
	for l: Array in LAMPS:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.72, 0.42)
		o.light_energy = l[3]
		o.omni_range = l[4]
		o.shadow_enabled = l == LAMPS[0]
		room.add_child(o)
		o.global_position = _w(l[0], l[2], l[1])
		lamps.append(o)
	var cam := Camera3D.new()
	cam.name = "FrameCamera"
	cam.far = 900.0
	cam.fov = 60.0
	valley.add_child(cam)
	cam.current = true
	for i in 60:
		await physics_frame
	_clear_block(valley)
	await process_frame
	if OS.get_cmdline_user_args().has("--probe"):
		_probe(valley)
		quit()
		return
	await _shoot(vp, cam, clock, VIEWS)


## Every view at every hour into out_dir, then quit.
func _shoot(vp: SubViewport, cam: Camera3D, clock, views: Dictionary) -> void:
	for hour: float in hours:
		for l in lamps:
			l.visible = hour == NIGHT
		for v: String in views:
			if not only.is_empty() and not only.has(v):
				continue
			if clock:
				clock.set_time(hour)
			var c: Vector3 = views[v][0]
			var t: Vector3 = views[v][1]
			cam.global_position = _w(c.x, c.y, c.z)
			cam.look_at(_w(t.x, t.y, t.z), Vector3.UP)
			for i in 14:
				await process_frame
			await create_timer(4.0).timeout
			await load("res://src/render/room_light.gd").settle(self)
			for i in 4:
				await process_frame
			var path := "%s/%s_%s.png" % [out_dir, v, "day" if hour == DAY else "night"]
			vp.get_texture().get_image().save_png(path)
			print("RESULT saved %s (%d draws, %d primitives)" % [path, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()


## In #2049's building (#2062): the waiting pieces and the small things placed by PropDressing in its own
## space, as the game will once they stop waiting; the camera in it.
func _in_building(valley: Node3D) -> void:
	building = valley.find_child("Building_" + LOT, true, false)
	if building == null:
		push_error("render_valley: no Building_%s in the valley (use --bare-room)" % LOT)
		quit(1)
		return
	var vp: SubViewport = root.find_child("GameViewport", true, false)
	var clock = valley.find_child("DayCycle", true, false)
	var spec: Dictionary = building.get(&"spec")
	var entries: Array = []
	for e: Dictionary in (spec.dressing as Dictionary).get("waiting", []):
		var c := e.duplicate(true)
		if String(c.kit) == "mug_case":
			c.at = [c.at[0], IN_BUILDING_MUG_Y, c.at[2]]
		entries.append(c)
	entries.append_array(IN_BUILDING_SMALL)
	var placed: Dictionary = load("res://src/props/prop_dressing.gd").place(building.get(&"_furnish"), entries, float(building.get(&"floor_top")), "barber_render")
	print("RESULT placed in the building: %s" % ", ".join(PackedStringArray(placed.keys())))
	var cam := Camera3D.new()
	cam.name = "FrameCamera"
	cam.far = 900.0
	cam.fov = 60.0
	valley.add_child(cam)
	cam.current = true
	for i in 60:
		await physics_frame
	await _shoot(vp, cam, clock, IN_BUILDING_VIEWS)


## Lot 13's grey block out of the way (the room stands in its place): the town's block mesh hidden
## (one mesh for every lot without a building; within this render's region the neighbours are spec
## buildings) and the lot's collider off.
func _clear_block(valley: Node3D) -> void:
	var hidden := 0
	for n in valley.find_children("BlockMesh", "MeshInstance3D", true, false):
		n.visible = false
		hidden += 1
	for c in valley.find_children("B_" + LOT, "CollisionShape3D", true, false):
		c.disabled = true
	print("RESULT block meshes hidden: %d" % hidden)


## The bare room: floor boards on sills, three walls of studs and boards, the ceiling boards over.
func _build_room(room: Node3D) -> void:
	var s = load("res://src/structures/structure.gd").new()
	s.structure_id = &"barber_room"
	room.add_child(s)
	s.global_position = origin
	var k := 0
	for i in 9:
		s.add_member("sill%d" % i, &"sill", &"framing", Vector3(0.15, 0.2, D), Vector3(0.1 + i * (W - 0.2) / 8.0, -0.12, -D * 0.5))
	for i in int(W / 0.15):
		s.add_member("fb%d" % i, &"floor_board", &"floor", Vector3(0.145, 0.025, D), Vector3(0.075 + i * 0.15, 0.0, -D * 0.5))
	for side: Array in [["w", 0.0], ["e", W]]:
		for i in 9:
			s.add_member("stud_%s%d" % [side[0], i], &"stud", &"framing", Vector3(0.1, H, 0.05), Vector3(float(side[1]) + (-0.05 if side[1] == 0.0 else 0.05) * 2.0, H * 0.5, -0.1 - i * (D - 0.2) / 8.0))
		for i in 20:
			s.add_member("wb_%s%d" % [side[0], i], &"board", &"framing", Vector3(0.02, 0.15, D), Vector3(float(side[1]) + (-0.01 if side[1] == 0.0 else 0.01), 0.075 + 0.15 * i, -D * 0.5))
	for i in 7:
		s.add_member("stud_b%d" % i, &"stud", &"framing", Vector3(0.05, H, 0.1), Vector3(0.1 + i * (W - 0.2) / 6.0, H * 0.5, -D - 0.08))
	for i in 20:
		s.add_member("wb_b%d" % i, &"board", &"framing", Vector3(W, 0.15, 0.02), Vector3(W * 0.5, 0.075 + 0.15 * i, -D - 0.01))
	# The shop's back wall (between the shop and the bath rooms) at 7.37, a door's gap at its east end.
	for i in 20:
		s.add_member("wp%d" % i, &"board", &"framing", Vector3(5.0, 0.15, 0.02), Vector3(2.5, 0.075 + 0.15 * i, -7.37))
	for i in 5:
		s.add_member("stud_p%d" % i, &"stud", &"framing", Vector3(0.05, H, 0.1), Vector3(0.1 + i * 1.2, H * 0.5, -7.44))
	for i in (int(D / 0.15) if roof else 0):
		s.add_member("cb%d" % i, &"board", &"framing", Vector3(W + 0.2, 0.025, 0.145), Vector3(W * 0.5, H + 0.0125, -0.075 - i * 0.15))
	s.infer_supports()
	# The game's interior fill (FalseFrontBuilding._add_interior_ambient's numbers): the sky's ambient
	# doesn't reach inside a building; DayCycle scales the group's probes with daylight.
	var probe := ReflectionProbe.new()
	probe.name = "InteriorAmbient"
	probe.size = Vector3(W, H, D)
	probe.interior = true
	probe.box_projection = true
	probe.intensity = 0.4
	probe.blend_distance = 0.3
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	probe.ambient_color = Color(1.0, 0.82, 0.62)
	probe.ambient_color_energy = 0.45
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.set_meta(&"night_ambient", 0.04)
	probe.add_to_group(&"interior_ambient")
	room.add_child(probe)
	probe.global_position = origin + Vector3(W * 0.5, H * 0.5, -D * 0.5)


func _spawn(room: Node3D, id: StringName, x: float, z: float, facing: float, up: float) -> void:
	var PK = load("res://src/props/prop_kit.gd")
	var def: Dictionary = PK.definition(id)
	var p: Node3D = PK.spawn(id, StringName("barber_%s_%d" % [id, room.get_child_count()])) if def.get("kind", "members") == "members" else PK.make(id)
	room.add_child(p)
	p.global_transform = Transform3D(Basis(Vector3.UP, _yaw(facing)), _w(x, up, z))


## One of ChatGPT's pieces sent back, drawn from its GLB (its own embedded maps), no body.
func _extra(room: Node3D, folder: String, x: float, z: float, facing: float, up: float) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file("%s/%s/%s.glb" % [extra_dir, folder, folder], state) != OK:
		push_warning("no GLB for %s" % folder)
		return
	var n := doc.generate_scene(state) as Node3D
	room.add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, _yaw(facing)), _w(x, up, z))


## What stands in front of the stations view's camera: the meshes whose box holds points along its
## line of sight (a check of the render, printed only).
func _probe(valley: Node3D) -> void:
	var c: Vector3 = VIEWS["stations"][0]
	var t: Vector3 = VIEWS["stations"][1]
	for k in 5:
		var f := k / 4.0
		var p := _w(lerpf(c.x, t.x, f), 0.6, lerpf(c.z, t.z, f))
		print("RESULT probe %s ground %.2f" % [p, load("res://src/world/ground.gd").height_in(self, p.x, p.z)])
		for m in valley.find_children("*", "GeometryInstance3D", true, false):
			var g := m as GeometryInstance3D
			if g.is_visible_in_tree() and (g.global_transform * g.get_aabb()).grow(0.01).has_point(p) and not String(g.get_path()).contains("BarberRoom"):
				print("RESULT   in %s (%s)" % [g.get_path(), g.get_class()])
