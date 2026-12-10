extends SceneTree
## The undertaker's in the game's own light (the building lab's step 5, #1174): the game's main scene in
## the valley (its real look, exposure and grade), the undertaker's built on its lot by ValleyWorld (his
## cellar dug), drawn from the target sheet's views (sheet/request.json) by our camera. The store's
## render_valley.gd with his views. Untyped where it names game classes: -s scripts compile before
## autoloads.
##
##   xvfb-run -a godot --rendering-driver vulkan -s res://experiments/building_lab/undertaker/render_valley.gd -- \
##       --out=DIR [--views=front,yard] [--size=1280x720] [--cpu]
##
## ~10-15 min a view under lavapipe; never two runs at once.

## name -> [camera, look at (the building's space: x along the front from its EAST corner (west is +x),
## z back from the front, y over the walk's street edge's ground; the floor at 1.15, the loft's at 4.76,
## the cellar's flags at -1.52), fov, hour, inside]. Outside by the sheet's late-afternoon sun; inside
## each camera at the room's far end, the leaves set aside; the cellar by its lamps.
const VIEWS := {
	"front": [Vector3(7.2, 1.7, -17.0), Vector3(3.0, 4.2, 0.0), 58.0, 17.0, false],
	"yard": [Vector3(-10.5, 1.8, 2.5), Vector3(-1.0, 1.4, 11.0), 62.0, 17.0, false],
	"rear": [Vector3(3.5, 2.4, 31.0), Vector3(-2.5, 2.8, 15.0), 60.0, 17.0, false],
	"showroom": [Vector3(3.6, 2.7, 5.05), Vector3(7.5, 2.0, 0.4), 72.0, 15.0, true],
	"parlour": [Vector3(0.45, 2.75, 5.0), Vector3(2.6, 1.6, 0.6), 72.0, 19.0, true],
	"workroom": [Vector3(9.3, 2.75, 7.0), Vector3(0.0, 2.2, 10.6), 72.0, 10.5, true],
	# #1190: the workroom's props (bench, its rack, the planks) from the room's west end, the building lab's view looking away.
	"bench": [Vector3(3.0, 2.7, 10.6), Vector3(7.9, 1.7, 6.85), 70.0, 10.5, true],  # (#1646: x 2.2 is the lumber room now: from the strip by the stair)
	"stair": [Vector3(2.75, 2.8, 9.8), Vector3(6.2, -1.2, 9.8), 72.0, 12.0, true],
	"coffins": [Vector3(9.1, 0.05, 8.0), Vector3(1.0, -0.9, 10.2), 74.0, 12.0, true],
	"embalming": [Vector3(8.7, 0.05, 14.6), Vector3(4.0, -1.1, 11.8), 74.0, 12.0, true],  # (x 8.7: #1477's fluids shelf stands at 9.1)
	"ice": [Vector3(5.6, 0.05, 12.3), Vector3(1.0, -1.0, 13.6), 74.0, 12.0, true],
	# #1474: views facing the props (the room views look past most of them): the showroom's coffins on their trestles,
	# the coffin store's rack and lantern, the embalming room's table, shelves and pump, the ice bin and cooler.
	"showroom_coffins": [Vector3(4.0, 2.75, 4.2), Vector3(6.4, 1.55, 1.7), 62.0, 15.0, true],
	"rack": [Vector3(2.9, 0.05, 8.0), Vector3(1.9, -0.85, 10.1), 72.0, 12.0, true],
	# #1477: from the table's head, west past the girder's post: the pump's stand, the carboys and the shelf of fluids on the
	# west wall (from the room's far corner the west wall hid them, edge-on).
	"embalming_shelves": [Vector3(7.1, 0.25, 12.0), Vector3(9.0, -0.8, 13.1), 70.0, 12.0, true],  # (#1721: off the turned table, x 5.12-6.88)
	# #1477: the workroom's coffin lid on its trestles under the yard window (`bench` looks away from it).
	# #1675: U14's critic saw "only a dark wall" (#1646's lumber partition at x 2.6): from inside the showroom's door, down
	# onto the coffin half made (3.9, 7.6) with the partition's doorway and the hatch beyond.
	"lid": [Vector3(5.6, 2.8, 6.1), Vector3(3.7, 1.55, 8.1), 62.0, 10.5, true],
	"ice_bin": [Vector3(2.9, 0.05, 11.6), Vector3(1.6, -0.95, 14.0), 70.0, 12.0, true],
	# #1502: the ice bin at 1 am (the cellar's lamps only, no sun): the noon view's streaks on its flags were the sun's
	# through the floor's board joints over it (gone at night), before the floor over the cellar was sealed.
	"ice_bin_night": [Vector3(2.9, 0.05, 11.6), Vector3(1.6, -0.95, 14.0), 70.0, 1.0, true],
	# #1506 U7: U6's coffin store west side (the floor stack, the leant lids, the safety coffin) and the pump's table close,
	# in no view till now; the front rooms' new dressing: the price board and the trimmings board by the street doors, the
	# order counter, its chair, the linens and the child's coffin by the window; the coffin half made, its clamps, the boards.
	"store_west": [Vector3(4.4, 0.05, 8.1), Vector3(8.0, -1.05, 8.9), 70.0, 12.0, true],
	"pump_close": [Vector3(7.45, 0.0, 12.85), Vector3(8.7, -0.85, 11.95), 56.0, 12.0, true],
	"showroom_front": [Vector3(6.2, 2.75, 4.9), Vector3(3.7, 1.55, 1.3), 68.0, 15.0, true],
	"counter": [Vector3(5.0, 2.65, 0.6), Vector3(8.7, 1.45, 2.3), 68.0, 15.0, true],
	# #1675: it looked west into #1646's partition ("only a dark wall"): from just inside the showroom's door east to the
	# bench corner, the bench standing out from the wall (the floor behind it), the carcass, the boards on the alley wall
	# (software checks: from the coffin half's side the half filled the frame; from the front wall's west corner the
	# showroom door's leaf did).
	"workroom_east": [Vector3(5.0, 3.0, 6.3), Vector3(9.0, 1.55, 7.4), 70.0, 10.5, true],
	# #1517 U9: the bench's top close (`bench` sees it from 6 m: its tools read "pale illegible lumps"), from the room in front.
	# (#1652: aimed higher, 1.95 -> 2.3: U13's critic saw the wall saws' blades with "no handles in frame")
	"bench_close": [Vector3(7.6, 2.95, 8.0), Vector3(7.8, 2.1, 5.9), 58.0, 10.5, true],  # (#1692: the bench 0.6 m out: back to 0.8 m off its front edge)
	# #1540 U11: the workroom's alley wall and the open floor by it (the saw horse, the planks, the second boards, a drift at
	# the bench's end), in no view till now: from the carcass's side, west.
	# #1639: the lumber room's side door open on the yard from the workroom, through the partition's doorway on
	# the stair's walk: the sun through the door onto the floor (Sean's reference), morning and afternoon.
	"side_door": [Vector3(6.2, 2.6, 9.3), Vector3(0.0, 1.6, 9.9), 70.0, 9.0, true],
	"side_door_pm": [Vector3(6.2, 2.6, 9.3), Vector3(0.0, 1.6, 9.9), 70.0, 15.5, true],
	"workroom_west": [Vector3(3.6, 2.75, 6.2), Vector3(9.4, 1.55, 9.4), 70.0, 10.5, true],
	# #1702 U17: the front close, from the street: the showroom's window (the sample coffin), the doors, the sign's east end.
	"porch": [Vector3(5.2, 1.7, -6.5), Vector3(6.6, 2.1, 0.0), 62.0, 15.0, false],
	# #1794 U22: the viewing room by day with its drapes drawn and late at night by its candles and the low lamp; the coffin's
	# head close (the candles, the crepe over the door, the bench); the showroom's families' corner (the settee, its table and
	# lamp, the open casket) by day and at night; the street window from the walk.
	"parlour_day": [Vector3(0.45, 2.75, 5.0), Vector3(2.6, 1.6, 0.6), 72.0, 14.0, true],
	"parlour_late": [Vector3(0.45, 2.75, 5.0), Vector3(2.6, 1.6, 0.6), 72.0, 23.0, true],
	"viewing_head": [Vector3(2.55, 2.75, 1.25), Vector3(1.4, 1.75, 4.1), 66.0, 20.0, true],
	"families": [Vector3(5.3, 2.75, 0.75), Vector3(9.2, 1.75, 2.1), 70.0, 15.0, true],
	"families_night": [Vector3(5.3, 2.75, 0.75), Vector3(9.2, 1.75, 2.1), 70.0, 21.0, true],
	"street_window": [Vector3(7.95, 1.75, -3.2), Vector3(7.95, 1.95, 1.4), 50.0, 15.0, false],
}

var out_dir := "build/undertaker_renders"
var only: PackedStringArray = []
## --hour=H: every view at that hour instead of its own (#1576: the sun through the windows at two times).
var hour := -1.0
var size := Vector2i(1280, 720)
var cpu := false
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
				for d in (kv[1] if kv.size() > 1 else "").split(",", false):
					var e := d.split("=")
					dials[e[0]] = e[1] if e[1].contains("|") else float(e[1])
				variants.append([kv[0], dials])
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
	load("res://src/world/valley_region.gd").for_render("undertaker", cams)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var overlay := main.get_node_or_null(^"DebugOverlay") as CanvasLayer
	if overlay:
		overlay.visible = false
	var vp: SubViewport = main.get_node(^"GameViewport")
	vp.size = size
	_vp = vp
	var valley: Node3D = main.find_child("Valley", true, false)
	var player = valley.get_node_or_null(^"Player")
	if player:
		player.input_enabled = false
		for w in player.get(&"weapons"):
			w.visible = false
		player.global_position = Vector3(0, -50, 0)
	var building: Node3D = valley.get(&"buildings").get("undertaker")
	if building == null:
		push_error("no undertaker in the valley")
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
	cam.name = "UndertakerCamera"
	cam.far = 900.0
	valley.add_child(cam)
	cam.current = true
	for i in 40:
		await physics_frame
	print("lamps in the building: %d" % building.find_children("*", "OilLamp", true, false).size())
	print(load("res://src/world/valley_region.gd").memory_line("loaded"))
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
			_set_look()
			cam.global_position = building.to_global(view[0])
			cam.look_at(building.to_global(view[1]), Vector3.UP)
			cam.fov = float(view[2])
			# Lavapipe: wait out the clock's re-blend of the look after the jump (~5 s, CLAUDE.md).
			for i in 40:
				await process_frame
			await create_timer(5.0).timeout
			# The lamps' bounces cast (RoomLight: a few a tick, the valley's in one queue, #1615).
			await load("res://src/render/room_light.gd").settle(self)
			_apply_lights()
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
			if "--dump-light" in OS.get_cmdline_user_args():
				_dump_light(vp, cam)
			var path := "%s/%s%s.png" % [out_dir, v, "" if var_[0] == "" else "_" + String(var_[0])]
			vp.get_texture().get_image().save_png(path)
			print("saved %s (%d draws)" % [path, draws])
			print(load("res://src/world/valley_region.gd").memory_line(v))
	if cpu:
		FileAccess.open(out_dir + "/cpu.txt", FileAccess.WRITE).store_string("\n".join(cpu_lines) + "\n")
	quit()


const LOOK_GROUPS := ["env", "real", "skylight", "sun", "grade", "finish", "view"]
var _look_dials := {}


var _look_before := {}  # each look address as it was before a variant first set it


func _set_look() -> void:
	var lp: Variant = load("res://src/debug/look_preset.gd")
	for k: String in _look_dials:
		if not _look_before.has(k):
			_look_before[k] = lp.get_value(self, k)
		if not lp.set_value(self, k, _look_dials[k]):
			push_error("look address not here: " + k)


func _apply(building: Node3D, dials: Dictionary) -> void:
	# (a variant's look dials back as they were; not LookPreset.reset: that also puts back what RealLook set
	# through it, the real look's AgX and SSIL, #1639's round 2)
	for k: String in _look_before:
		load("res://src/debug/look_preset.gd").set_value(self, k, _look_before[k])
	_look_dials.clear()
	_light_dials.clear()
	for e: Array in _wood_before:
		(e[0] as ShaderMaterial).set_shader_parameter(e[1], e[2])
	_wood_before.clear()
	_geo_before.reverse()
	for e: Array in _geo_before:
		(e[0] as Object).set(e[1], e[2])
	_geo_before.clear()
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
		elif k.begins_with("wood."):
			# (#1707) a scan_wood uniform on every library material drawn (`wood.warp_gain=0`): the moire's suspects.
			var u := StringName(k.substr(5))
			for m: ShaderMaterial in _wood_mats(root):
				_wood_before.append([m, u, m.get_shader_parameter(u)])
				var dv := str(dials[k])
				if u == &"bisect":
					m.set_shader_parameter(u, int(float(dv)))
				else:
					m.set_shader_parameter(u, Vector2(float(dv.get_slice("|", 0)), float(dv.get_slice("|", 1))) if dv.contains("|") else float(dv))
			print("wood dial %s on %d materials" % [u, _wood_mats(root).size()])
		elif k in LIGHT_DIALS:
			_light_dials[k] = float(dials[k])
		elif k in ["debug_draw", "ceiling_own", "ceiling_widen", "ceiling_drop", "joists"]:
			_apply_geo(building, k, float(dials[k]))
		elif k.get_slice(".", 0) in LOOK_GROUPS:
			# (#1639) any look address (LookPreset's: env., real., skylight., sun., grade., finish.), set again
			# after each view's clock (LightLooks re-blends the day's dials on the hour's change).
			_look_dials[k] = dials[k]
		else:
			push_error("unknown dial " + k)
	_set_look()
	print("variant: %s" % [dials])
	var rl := root.get_tree().get_first_node_in_group(&"room_light")
	if rl:
		rl.call(&"redo")


var _wood_before: Array = []
var _geo_before: Array = []  # [object, property, value before] (#1725's moire suspects)
var _vp: SubViewport


func _keep(o: Object, prop: StringName, v: Variant) -> void:
	_geo_before.append([o, prop, o.get(prop)])
	o.set(prop, v)


## (#1725) The moire's geometric suspects, a variant's dials: `debug_draw=N` (the viewport's: 1 unshaded),
## `shadows=0` every light's shadows off, `ceiling_own=1` the ceiling's boards out of their instanced batch
## (each its own mesh, as before), `ceiling_widen=W` each ceiling board W m wider across (its joints shut),
## `ceiling_drop=D` the ceiling D m lower, `joists=0` the loft's joists hidden. Members taken out of their
## batch stay out (put `ceiling_own` in the variant before).
func _apply_geo(building: Node3D, k: String, v: float) -> void:
	if k == "debug_draw":
		_keep(_vp, &"debug_draw", int(v))
		return
	var n := 0
	for m in building.get_members():
		var id := String(m.member_id).trim_prefix(String(building.structure_id) + "/")
		if k.begins_with("ceiling") and id.begins_with("ceiling/"):
			building.unbatch(m)
			if k == "ceiling_widen":
				_keep(m, &"scale", Vector3((m.size.x + v) / m.size.x, 1.0, 1.0))
			elif k == "ceiling_drop":
				_keep(m, &"position", m.position - Vector3(0.0, v, 0.0))
			n += 1
		elif k == "joists" and id.begins_with("floor/") and id.contains("/joist") and not id.begins_with("floor/ground"):
			building.unbatch(m)
			_keep(m, &"visible", v > 0.5)
			n += 1
	print("geo %s=%s on %d members" % [k, v, n])


## (#1725) The lights' dials, set after each view's light has settled (RoomLight and RealLook set the shadows
## themselves as the clock moves): `shadows`, `spot_shadows`, `omni_shadows`, `sun_shadows` 0 off (every light's,
## the spots', the lamps' and bounces', the sun's); `spot_bias`, `spot_nbias` the spots' shadow bias and normal bias.
const LIGHT_DIALS := ["shadows", "spot_shadows", "omni_shadows", "sun_shadows", "spot_bias", "spot_nbias", "omni_bias", "omni_nbias",
		"atlas", "atlas_quad", "seal", "floor", "far_omni_shadows", "hide_sun", "hide_spots", "hide_other_omnis", "hide_probes"]
var _light_dials := {}


func _apply_lights() -> void:
	var counts := {}
	for k: String in _light_dials:
		var v: float = _light_dials[k]
		if k == "atlas":
			_keep(_vp, &"positional_shadow_atlas_size", int(v))
			continue
		if k == "atlas_quad":
			for q in 4:
				_keep(_vp, StringName("positional_shadow_atlas_quad_%d" % q), int(v))
			continue
		if k == "seal" or k == "floor":
			var bld: Node3D = root.find_child("Valley", true, false).get(&"buildings").get("undertaker")
			if k == "seal":
				_keep(bld.get_node(^"CellarSeal"), &"visible", v > 0.5)
			else:
				for m in bld.get_members():
					if String(m.member_id).contains("floor/ground/board"):
						bld.unbatch(m)
						_keep(m, &"visible", v > 0.5)
			continue
		if k.begins_with("hide_"):
			var bld3: Node3D = root.find_child("Valley", true, false).get(&"buildings").get("undertaker")
			var n3 := 0
			var cls: String = {"hide_sun": "DirectionalLight3D", "hide_spots": "SpotLight3D", "hide_other_omnis": "OmniLight3D", "hide_probes": "ReflectionProbe"}[k]
			for l: Node3D in root.find_children("*", cls, true, false):
				if k == "hide_other_omnis" and bld3.to_local(l.global_position).y < 1.0 and bld3.to_local(l.global_position).distance_to(Vector3(5, 0, 11)) < 8.0:
					continue
				_keep(l, &"visible", false)
				n3 += 1
			print("%s: %d hidden" % [k, n3])
			continue
		if k == "far_omni_shadows":
			# every omni's shadows off but the undertaker's cellar's (its lamps under the floor)
			var bld2: Node3D = root.find_child("Valley", true, false).get(&"buildings").get("undertaker")
			for l: Light3D in root.find_children("*", "OmniLight3D", true, false):
				if bld2.to_local(l.global_position).y > 1.0 or bld2.to_local(l.global_position).distance_to(Vector3(5, 0, 11)) > 8.0:
					_keep(l, &"shadow_enabled", false)
			for l: Light3D in root.find_children("*", "SpotLight3D", true, false):
				_keep(l, &"shadow_enabled", false)
			continue
		for l: Light3D in root.find_children("*", "Light3D", true, false):
			var hit := k == "shadows" or (k.begins_with("spot") and l is SpotLight3D) or (k.begins_with("omni") and l is OmniLight3D) \
					or (k == "sun_shadows" and l is DirectionalLight3D)
			if not hit:
				continue
			if k.ends_with("shadows"):
				_keep(l, &"shadow_enabled", v > 0.5)
			elif k.ends_with("_bias"):
				_keep(l, &"shadow_bias", v)
			elif k.ends_with("_nbias"):
				_keep(l, &"shadow_normal_bias", v)
			counts[k] = int(counts.get(k, 0)) + 1
	var seal := (root.find_child("Valley", true, false).get(&"buildings").get("undertaker") as Node3D).get_node_or_null(^"CellarSeal") as Node3D
	print("seal: %s %s" % [seal, [] if seal == null else seal.get_children().map(func(c: Node) -> String: return "%s L%d v%s" % [(c as MeshInstance3D).mesh.size, (c as VisualInstance3D).layers, (c as Node3D).is_visible_in_tree()])])
	print("atlas %d quads %d %d %d %d; shadowed positional lights %d" % [_vp.positional_shadow_atlas_size, _vp.positional_shadow_atlas_quad_0, _vp.positional_shadow_atlas_quad_1,
			_vp.positional_shadow_atlas_quad_2, _vp.positional_shadow_atlas_quad_3,
			root.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return not l is DirectionalLight3D and l.is_visible_in_tree() and l.shadow_enabled).size()])
	var lit := []
	for l: Light3D in root.find_children("*", "Light3D", true, false):
		if l is OmniLight3D and l.is_visible_in_tree() and l.shadow_enabled:
			lit.append("mask %d" % l.shadow_caster_mask)
		if l.visible and l.shadow_enabled:
			lit.append("%s %s bias %.3f nbias %.2f at %s mode %s range %.1f" % [l.get_class(), l.get_parent().name, l.shadow_bias, l.shadow_normal_bias,
					l.global_position, l.get(&"omni_shadow_mode"), float(l.get(&"omni_range") if l is OmniLight3D else 0.0)])
	print("lights: %s; casting: %s" % [counts, lit])


## Every scan_wood material drawn under `n` (overrides, surfaces, batches).
func _wood_mats(n: Node, out: Array = [], seen: Dictionary = {}) -> Array:
	var mats: Array = []
	if n.get(&"_lib_mats") is Dictionary:
		mats.append_array((n.get(&"_lib_mats") as Dictionary).values())
	if n is GeometryInstance3D:
		mats.append((n as GeometryInstance3D).material_override)
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		for i in (n as MeshInstance3D).mesh.get_surface_count():
			mats.append((n as MeshInstance3D).get_surface_override_material(i))
			mats.append((n as MeshInstance3D).mesh.surface_get_material(i))
	if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
		var mm := (n as MultiMeshInstance3D).multimesh.mesh
		for i in mm.get_surface_count():
			mats.append(mm.surface_get_material(i))
	for m: Variant in mats:
		if m is ShaderMaterial and (m as ShaderMaterial).shader and (m as ShaderMaterial).shader.resource_path.ends_with("scan_wood.gdshader") \
				and not seen.has(m):
			seen[m] = true
			out.append(m)
	for c in n.get_children():
		_wood_mats(c, out, seen)
	return out


## The light as the picture's taken (`--dump-light`, #1615: the region's light against the whole valley's).
func _dump_light(vp: SubViewport, cam: Camera3D) -> void:
	var we := vp.find_child("WorldEnvironment", true, false) as WorldEnvironment
	var env := we.environment if we else null
	if env:
		print("LIGHT env exposure %.4f ambient %.4f sky %.3f fog %.5f vol %.5f vol_on %s ssao %s ssil %s glow %s" % [env.tonemap_exposure,
				env.ambient_light_energy, env.ambient_light_sky_contribution, env.fog_density, env.volumetric_fog_density,
				env.volumetric_fog_enabled, env.ssao_enabled, env.ssil_enabled, env.glow_enabled])
	var ca: CameraAttributes = cam.attributes if cam.attributes else (we.camera_attributes if we else null)
	if ca:
		print("LIGHT attributes exposure_multiplier %.4f" % ca.exposure_multiplier)
	var near := []
	for k in ["OmniLight3D", "SpotLight3D", "DirectionalLight3D", "ReflectionProbe", "FogVolume", "Decal"]:
		for n: Node3D in vp.find_children("*", k, true, false):
			var d := n.global_position.distance_to(cam.global_position)
			if not n.is_visible_in_tree() or (d > 25.0 and k != "DirectionalLight3D"):
				continue
			var e := ""
			if n is Light3D:
				e = "energy %.3f shadow %s colour %s" % [(n as Light3D).light_energy, (n as Light3D).shadow_enabled, (n as Light3D).light_color]
			elif n is ReflectionProbe:
				e = "ambient %.3f %s" % [(n as ReflectionProbe).ambient_color_energy, (n as ReflectionProbe).ambient_color]
			near.append("%s %s d %.1f %s" % [k, n.get_path(), d, e])
	near.sort()
	for l in near:
		print("LIGHT " + l)
