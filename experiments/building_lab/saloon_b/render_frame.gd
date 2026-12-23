extends SceneTree
## Saloon B on its valley lot (#848 step 1 the frame, #867 step 2 the look): the lab's renders of
## the building as built, in the game's own scene (the valley, the real look): the four sides, the
## corner, the well from the gallery, the bar room by day and by lamp, the dance hall. The doctor's
## light_views.gd, for this building. The valley's place posts and names are hidden.
##
##   xvfb-run -a godot --rendering-driver vulkan -s res://experiments/building_lab/saloon_b/render_frame.gd -- \
##       --out=DIR [--views=front,side,...] [--size=1280x720] [--cpu] [--variants=NAME:dial=v,dial=v;NAME2:...]
##
## --variants: each view once a variant, in one load, saved as VIEW_NAME.png: `day_fill`,
## `window_day` (the spec's `light`), `room.<RoomLightTuning dial>` (as the doctor's light_views.gd).
## `lamp.falloff|reach|energy` (#1768): every lamp of the building over the spec's `light.lamps` (falloff set, reach
## and energy times each lamp's as built).
## `moon_shafts` (#1831): the moon's dust shafts' gain (0 none). `moon_gaps` (#1838): 1 the board gaps' shafts by the moon too (0, the default: none). `day` (#1801): the DayCycle's day, so the moon's phase (1 full, 16 new); `look.<address>`: any LookPreset address
## (`look.room.opening_night_gain`), held over LightLooks' re-blend as the look groups' are.
## `shadows.tables` (#1786): a mask over the dressing's hanging_lamp_0..5 (bit N shades lamp N, 63 all six; 0 none);
## `wood_shadows` (#2118): 0 each structure's instanced wood batches cast their own, 1 through their joined shadows.
## `shadows.bar`: the two on the bar shade (1) or not (0). Unnamed, each lamp's as built. `shadows.halves`: those
## lamps' shadows in two passes (OilLamp.shadow_halves) for six. `hung.energy`/`hung.reach`: x the hung lamps' own.
##
## --mh=off (#2108; read by HumanBody.mh_studio_materials): a MetaHuman drawn as before the Studio's skin, eyes and grooms.
## --cpu: each view's render CPU (the frame's CPU side, RenderingServer's measure; x0.65 for Sean's
## core as perf_bench scales) over 30 frames, printed and written to cpu.txt, no pictures; and the
## building's members, the bodies in the world and its draws.
## ~10 min a view under lavapipe; never two runs at once.

## name -> [camera, look at (the building's space: x from its east corner, z back from Main Street,
## the ground floor at 0.95), fov, hour]. #1644: moved with the building's 12 ft narrowing (narrow.py's maps).
const VIEWS := {
	# The sheet's views by its ids (saloon_b/sheet/request.json), for tools/buildings/judge_pairs.py.
	"front": [Vector3(9.4, 2.4, -19.0), Vector3(9.4, 4.6, 0.0), 58.0, 11.0],
	# The corner from the crossroads at dusk, the lamps lit (the sheet's); `corner_day` in the afternoon.
	"corner": [Vector3(26.5, 1.9, -9.5), Vector3(13.6, 4.5, 3.4), 54.0, 19.4],
	"corner_day": [Vector3(26.5, 1.9, -9.5), Vector3(13.6, 4.5, 3.4), 54.0, 15.5],
	# Down Main Street from the east at dusk, ~25 m off: does the sign read (#886, THE NEW OCCIDENTAL)?
	"street_dusk": [Vector3(-14.0, 1.7, -12.0), Vector3(8.2, 7.6, 0.0), 54.0, 18.0],
	# The back and the yard from the north-east: the outside stair up the yard wall.
	"rear": [Vector3(-13.5, 4.2, 33.0), Vector3(4.5, 4.4, 15.0), 58.0, 10.0],
	# Inside from the corner doors: the bar on the right, the posts and girders, the well.
	"door": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 72.0, 15.5],
	# From behind the bar's far end, back toward the corner doors and the card tables under the well.
	"bar": [Vector3(1.2, 2.65, 12.3), Vector3(8.34, 2.4, 3.5), 72.0, 19.0],
	# The dance hall from its back corner by the well (#902: the yard's corner is the stage's wing now):
	# the front's doors to the balcony, the yard's windows.
	"dance": [Vector3(6.95, 6.6, 12.9), Vector3(2.0, 6.2, 3.0), 72.0, 19.0],
	# The stage (#902) from the dance floor at the hall's middle, by lamplight: the curtain shut, and
	# drawn open on the drop (a view's fifth: the curtain open).
	"stage": [Vector3(4.05, 6.55, 4.5), Vector3(4.05, 6.45, 12.5), 60.0, 19.0, false],
	"stage_open": [Vector3(4.05, 6.55, 4.5), Vector3(4.05, 6.45, 12.5), 60.0, 19.0, true],
	# From the gallery's back corner over the rail: the well, the card tables, the bar under the girders.
	"gallery": [Vector3(12.24, 6.55, 12.9), Vector3(6.3, 1.6, 6.0), 72.0, 19.0],
	# Not on the sheet: the side street, the yard, the bar room by lamp light (the two on the bar,
	# the wheel in the well, the wall lamps).
	"side": [Vector3(32.34, 2.6, 10.0), Vector3(12.84, 4.6, 10.6), 58.0, 15.5],
	"yard": [Vector3(-19.5, 3.2, 12.0), Vector3(0.0, 4.4, 11.0), 58.0, 10.0],
	"door_night": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 72.0, 21.0],
	# The gallery's handrail at a metre (#873): its rounded top and finger groove, the well beyond.
	"rail": [Vector3(12.39, 6.45, 9.7), Vector3(11.54, 5.75, 8.85), 60.0, 15.5],
	# Wear and dents at a metre (#901): the bar's top from a customer's place, the floor by the bar,
	# a card table's chairs; the bar room by lamplight.
	"bar_top": [Vector3(2.95, 2.65, 5.0), Vector3(1.9, 2.0, 5.9), 60.0, 15.5],
	"floor_near": [Vector3(3.9, 2.35, 5.2), Vector3(3.4, 0.95, 6.2), 60.0, 15.5],
	"chair": [Vector3(7.0, 2.2, 1.9), Vector3(5.9, 1.25, 2.8), 60.0, 15.5],
	"bar_room_night": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 72.0, 21.5],
	# (#1801) the bar's camera at night: toward the front windows and the corner doors, the moonlit sky in them.
	"bar_night": [Vector3(1.2, 2.65, 12.3), Vector3(8.34, 2.4, 3.5), 72.0, 21.5],
	# (#1804) Main Street at night from the east (street_dusk's camera): the moon outside.
	"street_night": [Vector3(-14.0, 1.7, -12.0), Vector3(8.2, 7.6, 0.0), 54.0, 21.5],
	# (#1838) the gallery's camera at 21:30, the moon's hour: its light through the gallery's windows.
	"gallery_night": [Vector3(12.24, 6.55, 12.9), Vector3(6.3, 1.6, 6.0), 72.0, 21.5],
	# The period grades' sheet (#1746): Main Street at golden hour from the east (street_dusk's camera at
	# 17.6), and a man close up in the bar room at night (the camera put in front of the man nearest the
	# bar's middle: `man_close`, its numbers unused).
	"street_golden": [Vector3(-14.0, 1.7, -12.0), Vector3(8.2, 7.6, 0.0), 54.0, 17.6],
	"man_close": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 45.0, 21.5],
	# (#2108) the barkeep's face at 0.9 m by lamplight, a little below his eyes (he looks down at his
	# bar): man_close's man, framed on his head bone.
	"barman_face": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 38.0, 21.5],
	# (#2108, Sean: more of him) the same at other angles (FACE_VIEWS), by day in the bar, and a man on
	# Main Street in front of the saloon in the afternoon sun and at golden hour.
	"barman_left": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 38.0, 21.5],
	"barman_right": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 38.0, 21.5],
	"barman_profile": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 38.0, 21.5],
	"barman_day": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 38.0, 15.5],
	"street_face": [Vector3(9.4, 2.4, -19.0), Vector3(9.4, 4.6, 0.0), 38.0, 15.0],
	"street_side": [Vector3(9.4, 2.4, -19.0), Vector3(9.4, 4.6, 0.0), 38.0, 15.0],
	"street_golden_face": [Vector3(9.4, 2.4, -19.0), Vector3(9.4, 4.6, 0.0), 38.0, 17.6],
	# (#2126) a man with his hat on standing in the open street in the full afternoon sun (street_face
	# caught a hatless man in the saloon's shaded doorway): moved out into a spot the sun reaches.
	"street_sun": [Vector3(9.4, 2.4, -19.0), Vector3(9.4, 4.6, 0.0), 38.0, 14.5],
	# (#2132, the look audit) Main Street from the east (street_dusk's camera) at dawn and at noon, beside
	# street_golden and street_night: the street's four times against the look bible.
	"street_dawn": [Vector3(-14.0, 1.7, -12.0), Vector3(8.2, 7.6, 0.0), 54.0, 6.4],
	"street_noon": [Vector3(-14.0, 1.7, -12.0), Vector3(8.2, 7.6, 0.0), 54.0, 12.0],
	# (#2127, the characters lane's) a man at a card table at night from where you'd stand, at 1, 3 and 10 m:
	# the player's eye height and the game's field of view (the numbers here unused but the hour).
	"card_1m": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 75.0, 21.5],
	"card_3m": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 75.0, 21.5],
	"card_10m": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 75.0, 21.5],
	# (#2127 step 3, the characters lane's) a man of the view's own (STOOD), the same one every run, stood where
	# you'd talk to him: behind the bar by its lamp, between the card tables, in Main Street's noon sun.
	"talk_bar": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 75.0, 21.5],
	"talk_bar_face": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 75.0, 21.5],
	"talk_card": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 75.0, 21.5],
	"talk_card_3m": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 75.0, 21.5],
	"talk_noon": [Vector3(9.4, 2.4, -19.0), Vector3(9.4, 4.6, 0.0), 75.0, 12.0],
}
## (#2127) a talk view -> [where he stands (building space; INF: the street, in the sun), where he faces (from
## him), how far off you are]. He's cast as any man in town (`person_id`), with no mind: his face is the game's
## own (FaceLife's glint and FaceLight's fill and rim), his place and look the same in a before and an after.
## A fourth: the lens (degrees; `talk_bar_face`, step 4: his face filling the frame, for his eyes and lids in a film).
const STOOD := {"talk_bar": [Vector3(1.5, 0.95, 5.9), Vector3(1, 0, 0.05), 1.2],
	"talk_bar_face": [Vector3(1.5, 0.95, 5.9), Vector3(1, 0, 0.05), 0.8, 24.0],
	"talk_card": [Vector3(8.2, 0.95, 8.5), Vector3(-1, 0, 0), 1.2],
	"talk_card_3m": [Vector3(8.2, 0.95, 8.5), Vector3(-1, 0, 0), 3.0],
	"talk_noon": [Vector3.INF, Vector3.ZERO, 1.2]}
const STOOD_ID := &"face_lab_0"   # (the face lab's man with his hat on)
## (#2108) a face view -> [where (bar: the barkeep, street: the man nearest the saloon's front on Main
## Street), the camera's angle round him from his front, degrees].
const FACE_VIEWS := {"barman_face": ["bar", 12.0], "barman_left": ["bar", 40.0], "barman_right": ["bar", -40.0],
	"barman_profile": ["bar", 75.0], "barman_day": ["bar", 12.0], "street_face": ["street", 12.0],
	"street_side": ["street", 45.0], "street_golden_face": ["street", 25.0], "street_sun": ["sun", 20.0],
	"card_1m": ["card", 0.0, 1.0], "card_3m": ["card", 0.0, 3.0], "card_10m": ["card", 0.0, 10.0]}
## (#2127) the card tables' middles in the bar room (config/buildings/saloon_b.json furniture), the bar room's rect.
const CARD_TABLES := [Vector3(8.2, 0.95, 6.5), Vector3(9.1, 0.95, 10.55)]
const BAR_ROOM := Rect2(0.4, 0.4, 12.0, 12.66)
## The period grades by a variant's `grade` dial (#1746): 0 none, 1 A, 2 B, 3 C; 4 A dialled back (#1801).
const GRADES := ["none", "remington", "albumen", "bierstadt", "remington_soft"]

var out_dir := "build/saloon_b_frame"
var only: PackedStringArray = []
## --hour=H: every view at that hour instead of its own (#1576: the sun through the windows at two times).
var hour := -1.0
var size := Vector2i(1280, 720)
var cpu := false
## --film=DIR [--film-secs=S] (#1576): the first view's frames for S s (run with --fixed-fps 30), a shot
## fired in the room halfway to stir its dust; encode DIR's frame_*.png.
var film := ""
var film_secs := 12.0
var variants: Array = []  # [[name, {dial: value}]]
var _day := 1  # the variant's `day` (#1801)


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
		elif a.begins_with("--film="):
			film = a.substr(7)
		elif a.begins_with("--film-secs="):
			film_secs = float(a.substr(12))
		elif a == "--cpu":
			cpu = true
		elif a.begins_with("--variants="):
			for part in a.substr(11).split(";", false):
				var parts := part.split(":")
				var dials := {}
				for d in (parts[1] if parts.size() > 1 else "").split(",", false):
					var kv := d.split("=")
					dials[kv[0]] = float(kv[1])
				variants.append([parts[0], dials])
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
	var building: Node3D = valley.get(&"buildings").get("saloon")
	if building == null:
		push_error("no saloon built in the valley")
		quit(1)
		return
	for n in valley.find_children("L_*", "Label3D", true, false) + valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	# (#1801) the HUD's lines off (a plain start's "Dawn." line over the night views): the world only.
	for n in vp.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var clock = valley.find_child("DayCycle", true, false)
	if clock:
		clock.set_physics_process(false)
	var cam := Camera3D.new()
	cam.name = "FrameCamera"
	cam.far = 900.0
	valley.add_child(cam)
	cam.current = true
	for i in 40:
		await physics_frame
	var bodies := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CollisionObject3D:
			bodies += 1
		stack.append_array(n.get_children())
	var lines: PackedStringArray = []
	lines.append("saloon B in the valley: %d members, %d lamps; %d collision bodies in the world" % [building.get_members().size(),
			building.find_children("*", "OilLamp", true, false).size(), bodies])
	print(lines[0])
	var vp_rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	if variants.is_empty():
		variants = [["", {}]]
	for var_: Array in variants:
		_apply(building, var_[1])
		var suffix := "" if String(var_[0]) == "" else "_" + String(var_[0])
		for v: String in VIEWS:
			if not only.is_empty() and not only.has(v):
				continue
			var view: Array = VIEWS[v]
			if clock:
				clock.day = _day
				clock.set_time(hour if hour >= 0.0 else float(view[3]))
			_set_look()
			cam.global_position = building.to_global(view[0])
			cam.look_at(building.to_global(view[1]), Vector3.UP)
			cam.fov = float(view[2])
			if (v == "man_close" or FACE_VIEWS.has(v) or STOOD.has(v)) and not _frame_man(building, cam, v):
				continue
			var drawn = building.get(&"curtain")
			if drawn:
				drawn.set_open(view.size() > 4 and bool(view[4]), true)
			# (the look re-blends after a clock jump: a frame is ~15 s under lavapipe here, so a few do)
			for i in 14:
				await process_frame
			_set_look()  # (#1801: again, over the re-blend those frames made)
			await create_timer(5.0).timeout
			# The lamps' bounces cast (RoomLight: a few a tick, the valley's in one queue, #1615).
			await load("res://src/render/room_light.gd").settle(self)
			for i in 4:
				await process_frame
			if FACE_VIEWS.has(v) or STOOD.has(v):
				# (he's moved over the settle: framed again on his head as it is now)
				_frame_man(building, cam, v)
				for i in 2:
					await process_frame
			var draws: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			print("  %s%s: %d draws, %d objects (%s)" % [v, suffix, draws,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), _shaft_line(building)])
			if cpu:
				var ms: Array[float] = []
				var gpu: Array[float] = []  # (#1576: the GPU's time too)
				for i in 20:
					await process_frame
					ms.append(RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu())
					gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp_rid))
				ms.sort()
				gpu.sort()
				var line := "%s%s: render CPU median %.2f ms here, %.2f at Sean's (x0.65); GPU %.2f ms; %d draws" % [v, "" if var_[0] == "" else " " + String(var_[0]), ms[10], ms[10] * 0.65, gpu[10], draws]
				print(line)
				lines.append(line)
				continue
			if film != "":
				DirAccess.make_dir_recursive_absolute(film)
				var n := int(film_secs * 30.0)
				var said := _talk_lines(cam) if STOOD.has(v) else []
				for i in n:
					for l: Array in said:
						if i == int(float(l[0]) * 30.0):
							# (the lab's own: no voice or words, only who is talking, for his eyes to find)
							root.get_node(^"Events").spoke.emit(l[1], l[2])
							print("film %.1f s: %s talks" % [float(l[0]), (l[1] as Node).name])
					if said.is_empty() and i == n / 2:
						root.get_node(^"Events").shot_fired.emit(cam.global_position + cam.global_basis.x * 0.6, -cam.global_basis.z, null)
					await process_frame
					if DisplayServer.get_name() != "headless":   # (headless: a dry run of the film's beats)
						vp.get_texture().get_image().save_png("%s/frame_%04d.png" % [film, i])
					elif STOOD.has(v) and i % 15 == 0:
						var fl := _stood.get_node_or_null(^"FaceLife")
						print("  %.1f s: looks at %s, eyes %s, head %s" % [i / 30.0, fl.call(&"looking_at") if fl else null,
								(fl.get(&"gaze") as Node).call(&"looking") if fl else null, (_stood.get(&"pose_offsets") as Dictionary).get(&"head")])
				print("filmed %d frames to %s" % [n, film])
				quit()
				return
			var path := "%s/%s%s.png" % [out_dir, v, suffix]
			var img := vp.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
			if img == null:
				continue   # (headless: a dry run of the framing, its lines printed)
			img.save_png(path)
			print(load("res://src/world/valley_region.gd").memory_line(v))
			print("saved %s (%d draws%s)" % [path, draws, _shaft_line(building)])
	if cpu:
		FileAccess.open(out_dir + "/cpu.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	quit()


## A variant's dials (the doctor's light_views.gd): the spec's `light` numbers and RoomLight's.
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


var _lamps_before := {}  # lamp -> [attenuation, range, energy, casts_shadows] as built


## (#1786) a lamp's shadow on or off, as OilLamp sets it up (its far-camera rules then run on it).
func _shade(n: Node, on: bool) -> void:
	n.set(&"casts_shadows", on)
	var light := n.get(&"_light") as OmniLight3D
	if light:
		light.shadow_enabled = on
		light.shadow_caster_mask = Layers.ALL_BUT_WALLS
		light.light_cull_mask = 0xFFFFF & ~int(n.get(&"cull_out"))


func _shadow_dial(building: Node3D, what: String, v: int) -> void:
	for n: Node in building.find_children("*", "OilLamp", true, false):
		if what == "bar" and n.has_meta(&"on_bar"):
			_shade(n, v != 0)
		elif what == "tables" and String(n.get_meta(&"dress_id", "")).begins_with("hanging_lamp_"):
			_shade(n, ((v >> int(String(n.get_meta(&"dress_id")).trim_prefix("hanging_lamp_"))) & 1) == 1)
		elif what == "halves" and (n.has_meta(&"on_bar") or String(n.get_meta(&"dress_id", "")).begins_with("hanging_lamp_")):
			n.set(&"shadow_halves", v != 0)
		elif what != "bar" and what != "tables" and what != "halves":
			push_error("unknown shadows dial " + what)
			return


func _lamp_dial(building: Node3D, what: String, v: float) -> void:
	for n: Node in building.find_children("*", "OilLamp", true, false):
		var was: Array = _lamps_before[n]
		var light := n.get(&"_light") as OmniLight3D
		match what:
			"falloff":
				n.set(&"attenuation", v)
			"reach":
				n.set(&"light_range", float(was[1]) * v)
				if light:
					light.omni_range = float(was[1]) * v
			"energy":
				n.set(&"energy", float(was[2]) * v)
			_:
				push_error("unknown lamp dial " + what)


func _apply(building: Node3D, dials: Dictionary) -> void:
	# (a variant's look dials back as they were; not LookPreset.reset: that also puts back what RealLook set
	# through it, the real look's AgX and SSIL, #1639's round 2)
	for k: String in _look_before:
		load("res://src/debug/look_preset.gd").set_value(self, k, _look_before[k])
	_look_dials.clear()
	# (#1768) the lamps back as built, before this variant's `lamp.*`
	for n: Node in building.find_children("*", "OilLamp", true, false):
		if not _lamps_before.has(n):
			_lamps_before[n] = [n.get(&"attenuation"), n.get(&"light_range"), n.get(&"energy"), n.get(&"casts_shadows"), n.get(&"shadow_halves")]
		var was: Array = _lamps_before[n]
		n.set(&"shadow_halves", was[4])
		if bool(n.get(&"casts_shadows")) != bool(was[3]):
			_shade(n, bool(was[3]))
		n.set(&"attenuation", was[0])
		n.set(&"light_range", was[1])
		n.set(&"energy", was[2])
		var light := n.get(&"_light") as OmniLight3D
		if light:
			light.omni_range = float(was[1])
	_day = 1
	var shafts: Variant = load("res://src/render/sun_shafts.gd")
	if shafts.tune().moon_gaps:  # (#1838) back to the default before this variant's
		shafts.tune().moon_gaps = false
		if shafts.find(self):
			shafts.find(self).redo()
	# (#2118) `wood_shadows`: 0 each structure's instanced wood batches cast their own, 1 (as built) through
	# their joined shadows (Structure.join_wood_shadows).
	for st in root.get_tree().get_nodes_in_group(&"structures"):
		st.call(&"join_wood_shadows", float(dials.get("wood_shadows", 1.0)) > 0.5)
	if dials.is_empty():
		return
	var probe := building.get_node_or_null(^"InteriorAmbient") as ReflectionProbe
	for k: String in dials:
		var v: float = dials[k]
		if k == "day_fill":
			probe.set_meta(&"day_ambient", v)
		elif k == "window_day":
			building.set_meta(&"room_window_gain", v)
		elif k == "sun_dust":
			# (#1576: 0 full, 1 low, 2 off; SunShafts redoes itself on the change.)
			root.get_node(^"Settings").set_sun_dust([&"full", &"low", &"off"][int(dials[k])], false)
		elif k == "moon_shafts":
			# (#1831) the moon's shafts and motes: SunShaftTuning.moon_gain (0 none)
			load("res://src/render/sun_shafts.gd").tune().moon_gain = v
		elif k == "moon_gaps":
			# (#1838) the board gaps' shafts by the moon too (SunShaftTuning.moon_gaps; 0 off, the default)
			load("res://src/render/sun_shafts.gd").tune().moon_gaps = v != 0.0
			var ss: Variant = load("res://src/render/sun_shafts.gd").find(self)
			if ss:
				ss.redo()
		elif k == "day":
			# (#1801) the DayCycle's day number: the moon's phase (day 1 full, ~16 new)
			_day = int(v)
		elif k.begins_with("look."):
			# (#1801) any LookPreset address (room.*, day.*), set again after each view's clock as LOOK_GROUPS'
			_look_dials[k.substr(5)] = v
		elif k == "grade":
			# (#1746: Settings re-picks the light over the grade at once)
			root.get_node(^"Settings").set_period_grade(GRADES[int(v)])
		elif k.begins_with("lamp."):
			# (#1768) every lamp in the building, over the spec's `light.lamps`: falloff (=), reach and energy (x),
			# from each lamp's own as the variant first found it (so variants don't stack).
			_lamp_dial(building, k.substr(5), v)
		elif k.begins_with("hung."):
			for n: Node in building.find_children("*", "OilLamp", true, false):
				if String(n.get_meta(&"dress_id", "")).begins_with("hanging_lamp_"):
					var was: Array = _lamps_before[n]
					var light := n.get(&"_light") as OmniLight3D
					if k == "hung.energy":
						n.set(&"energy", float(was[2]) * v)
					elif k == "hung.reach":
						n.set(&"light_range", float(was[1]) * v)
						light.omni_range = float(was[1]) * v
		elif k == "wood_shadows":
			pass  # (above)
		elif k.begins_with("shadows."):
			_shadow_dial(building, k.substr(8), int(v))
		elif k.begins_with("room."):
			# (RoomLight can't be named here: an -s script compiles it before the autoloads.)
			load("res://config/room_light.tres").set(StringName(k.substr(5)), v)
		elif k.get_slice(".", 0) in LOOK_GROUPS:
			# (#1639) any look address (LookPreset's), set again after each view's clock: LightLooks re-blends.
			_look_dials[k] = v
		else:
			push_error("unknown dial " + k)
	_set_look()
	print("variant: %s" % [dials])
	var rl := root.get_tree().get_first_node_in_group(&"room_light")
	if rl:
		rl.call(&"redo")


## The saloon's shafts now (#1669): its boxes, by kind, and its motes.
func _shaft_line(building: Node3D) -> String:
	var ss: Variant = load("res://src/render/sun_shafts.gd").find(self)
	if ss == null or ss.house_of(building) == null:
		return "no shafts"
	var h: Variant = ss.house_of(building)
	var kinds := {}
	for box: Dictionary in h.boxes:
		kinds[box.kind] = int(kinds.get(box.kind, 0)) + 1
	return "%d shaft boxes %s, %d motes" % [h.boxes.size(), kinds, h.motes.amount if is_instance_valid(h.motes) else 0]


## The camera 1.4 m in front of the barkeep (else the man nearest the bar room's middle), at his eyes, looking at his face
## (#1746's man close up). False (and said) if no one stands within 12 m of it.
func _frame_man(building: Node3D, cam: Camera3D, view := "") -> bool:
	if STOOD.has(view):
		return _frame_stood(building, cam, view)
	var face_only := FACE_VIEWS.has(view)
	if face_only and FACE_VIEWS[view][0] == "sun" and not _man_into_sun(building):
		return false
	var street: bool = face_only and FACE_VIEWS[view][0] in ["street", "sun"]
	if face_only and FACE_VIEWS[view][0] == "card":
		return _frame_card_man(building, cam, float(FACE_VIEWS[view][2]))
	var mid := building.to_global(Vector3(9.4, 0.95, -8.0) if street else Vector3(5.0, 0.95, 6.0))
	var best: Node3D = null
	for n: Node in get_nodes_in_group(&"people"):
		var p := n as Node3D
		if p and p.is_visible_in_tree() and p.global_position.distance_to(mid) < (25.0 if street else 12.0) \
				and (FACE_VIEWS.get(view, [""])[0] != "sun" or p == _sun_man):
			if street and p.name == &"Barkeep":
				continue
			if best == null or p.global_position.distance_to(mid) < best.global_position.distance_to(mid):
				best = p
			if not street and p.name == &"Barkeep":  # (he stays behind his bar; the townsfolk walk off during the settle)
				best = p
				break
	if best == null:
		push_error("man_close: no one within 12 m of the bar room's middle")
		return false
	var face := best.global_position + Vector3(0, 1.62, 0)
	var fwd := -best.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	cam.global_position = face + fwd * 1.4 + Vector3(0, 0.02, 0) + fwd.cross(Vector3.UP) * 0.25
	cam.look_at(face - Vector3(0, 0.12, 0), Vector3.UP)
	var sk := best.get(&"skeleton") as Skeleton3D
	if face_only and sk and sk.find_bone("head") >= 0:
		# His head bone's place now (his pose: he leans over his bar), the eyes ~8 cm over it.
		var head := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head"))).origin + Vector3(0, 0.08, 0)
		var dir := fwd.rotated(Vector3.UP, deg_to_rad(float(FACE_VIEWS[view][1])))
		# A little below his eyes (under his brim), less so in the street where he stands upright.
		cam.global_position = head + dir * 0.85 + Vector3(0, -0.22 if street else -0.38, 0)
		cam.look_at(head - Vector3(0, 0.04, 0), Vector3.UP)
	print("man_close: %s at %s" % [best.name, best.global_position])
	return true


## (#2127) The man nearest a card table (not the barkeep), framed from `dist` metres as you'd see him: the
## camera at your standing eye height, the game's field of view, looking at his head, on the bearing round
## him (his front first, then further round) that keeps it inside the bar room.
func _frame_card_man(building: Node3D, cam: Camera3D, dist: float) -> bool:
	var best: Node3D = null
	var best_d := INF
	for n: Node in get_nodes_in_group(&"people"):
		var p := n as Node3D
		if p == null or not p.is_visible_in_tree() or p.name == &"Barkeep":
			continue
		for t: Vector3 in CARD_TABLES:
			var d := p.global_position.distance_to(building.to_global(t))
			if d < best_d:
				best_d = d
				best = p
	if best == null or best_d > 2.5:
		push_error("card: no one at a card table")
		return false
	var sk := best.get(&"skeleton") as Skeleton3D
	var head := best.global_position + Vector3(0, 1.25, 0)
	if sk and sk.find_bone("head") >= 0:
		head = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head"))).origin + Vector3(0, 0.08, 0)
	var fwd := -best.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var floor_y := building.to_global(Vector3.ZERO).y
	var eye := floor_y + float((load("res://config/player_tuning.tres") as Resource).get(&"stand_eye_height"))
	var pos := Vector3.INF
	for a in [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0, 120.0, -120.0, 150.0, -150.0, 180.0]:
		var c := head + fwd.rotated(Vector3.UP, deg_to_rad(a)) * dist
		var local := building.to_local(c)
		if BAR_ROOM.has_point(Vector2(local.x, local.z)):
			pos = Vector3(c.x, eye, c.z)
			break
	if pos == Vector3.INF:
		push_error("card: no bearing %.0f m from him inside the bar room" % dist)
		return false
	cam.global_position = pos
	cam.look_at(head - Vector3(0, 0.04, 0), Vector3.UP)
	var settings = root.get_node_or_null(^"Settings")
	cam.fov = float(settings.fov) if settings else 75.0
	print("card: %s at %s, %.0f m" % [best.name, best.global_position, dist])
	return true


## (#2126, street_sun) the man stood in the open street in full sun, his hat on: one of the townsfolk
## near the saloon with a hat (and his beard, if any man near has both), moved out into the street
## where a ray to the sun is clear of the buildings, turned to the sun, and held there (his mind
## stilled, so the settle doesn't walk him back into the shade).
var _sun_man: Node3D = null


func _man_into_sun(building: Node3D) -> bool:
	if _sun_man == null:
		var best: Node3D = null
		var best_score := -INF
		var mid := building.to_global(Vector3(9.4, 0.95, -8.0))
		for n: Node in get_nodes_in_group(&"people"):
			var p := n as Node3D
			if p == null or not p.is_visible_in_tree() or p.name == &"Barkeep" or p.global_position.distance_to(mid) > 40.0:
				continue
			var hat := false
			var beard := false
			var meshes: Dictionary = p.get(&"skin_meshes") if p.get(&"skin_meshes") is Dictionary else {}
			for key: String in meshes:
				var mi := meshes[key] as MeshInstance3D
				if mi and mi.is_visible_in_tree():
					hat = hat or key.begins_with("hat")
					beard = beard or key.begins_with("beard")
			if not hat or bool(p.get(&"hat_off")):
				continue
			var score := (10.0 if beard else 0.0) - p.global_position.distance_to(mid)
			if score > best_score:
				best_score = score
				best = p
		if best == null:
			push_error("street_sun: no man with his hat on near the saloon (%s)" % ", ".join(get_nodes_in_group(&"people").map(
					func(n: Node) -> String: return "%s %.0f m %s" % [n.name, (n as Node3D).global_position.distance_to(mid),
					",".join((n.get(&"skin_meshes") as Dictionary).keys().filter(func(k: String) -> bool: return k.begins_with("hat")))])))
			return false
		_sun_man = best
	var sun := get_first_node_in_group(&"day_cycle")
	var light: DirectionalLight3D = sun.get(&"sun") if sun else null
	var to_sun := light.global_basis.z.normalized() if light else Vector3(0.3, 0.8, -0.5).normalized()
	var spot := _sunny_spot(building, to_sun)
	if spot == Vector3.INF:
		push_error("street_sun: no spot in the street the sun reaches")
		return false
	_sun_man.global_position = spot
	var flat := Vector3(to_sun.x, 0.0, to_sun.z)
	_sun_man.call(&"face", spot + (flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD) * 5.0)
	_sun_man.call(&"set_pose", &"stand")
	_sun_man.call(&"_apply_pose", 0.0, true)
	_sun_man.process_mode = Node.PROCESS_MODE_DISABLED
	print("street_sun: %s in the sun at %s" % [_sun_man.name, spot])
	return true


## A spot in Main Street in front of the saloon with nothing between a man's head there and the sun (INF: none).
func _sunny_spot(building: Node3D, to_sun: Vector3) -> Vector3:
	var space := (building.get_world_3d() as World3D).direct_space_state
	var spot := Vector3.INF
	for i in 13:
		var at := building.to_global(Vector3(9.4 + (i % 3 - 1) * 2.0, 0.0, -12.0 - float(i / 3) * 1.5))
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 20.0, at + Vector3.DOWN * 20.0))
		if down.is_empty():
			continue
		var ground: Vector3 = down.position
		# Sun on his face and hat: nothing between his head and the sun.
		var head := ground + Vector3.UP * 1.65
		var q := PhysicsRayQueryParameters3D.create(head, head + to_sun * 200.0)
		if space.intersect_ray(q).is_empty():
			spot = ground
			break
	return spot


var _stood: Node3D = null


## (#2127 step 4) A talk view's film: who talks when, for his face to answer: [seconds in, who, the line]. You
## (the camera) talk, then a man stood at his left (out of the picture), then you again.
func _talk_lines(cam: Camera3D) -> Array:
	var other: Node3D = load("res://src/bodies/human_body.gd").new()
	other.name = "ManAtHisSide"
	other.set(&"body_model", &"outlaw")
	other.set(&"person_id", &"face_lab_1")
	other.set(&"rng_seed", 11)
	other.set(&"has_gun", false)
	_stood.get_parent().add_child(other)
	var front := -_stood.global_basis.z.normalized()
	other.global_position = _stood.global_position + front * 0.9 + front.cross(Vector3.UP) * -1.7
	other.call(&"set_pose", &"stand")
	other.call(&"face", _stood.global_position)
	return [[2.0, cam, "I rode in this morning and I am looking for a man they call Kett"],
		[8.0, other, "He was in here last night and he left before the lamps were lit"],
		[14.0, cam, "Then tell me which way he rode and I will be gone from here"]]


## (#2127) The view's own man stood in his place (STOOD), and you at your standing eye height in front of him.
## --hat-off: his hat taken off as at a grave.
func _frame_stood(building: Node3D, cam: Camera3D, view: String) -> bool:
	var want: Array = STOOD[view]
	var at: Vector3
	var front: Vector3
	if (want[0] as Vector3).is_finite():
		at = building.to_global(want[0])
		front = (building.global_basis * (want[1] as Vector3)).normalized()
	else:
		var clock := get_first_node_in_group(&"day_cycle")
		var to_sun: Vector3 = (clock.get(&"sun") as DirectionalLight3D).global_basis.z.normalized()
		at = _sunny_spot(building, to_sun) if _stood == null or _stood.get_meta(&"view", "") != view else _stood.global_position
		if not at.is_finite():
			push_error("%s: no spot in the street the sun reaches" % view)
			return false
		front = Vector3(to_sun.x, 0.0, to_sun.z).normalized().rotated(Vector3.UP, deg_to_rad(20.0))
	if _stood == null:
		_stood = load("res://src/bodies/human_body.gd").new()
		_stood.set(&"body_model", &"outlaw")
		_stood.set(&"person_id", STOOD_ID)
		_stood.set(&"rng_seed", 7)
		_stood.set(&"has_gun", false)
		building.get_parent().add_child(_stood)
	if _stood.get_meta(&"view", "") != view:
		_stood.set_meta(&"view", view)
		_stood.global_position = at
		_stood.call(&"set_pose", &"stand")
		_stood.call(&"face", at + front * 5.0)
		if "--hat-off" in OS.get_cmdline_user_args():
			load("res://src/missions/funeral.gd")._hat(_stood, false)  # (#2127 step 5: his hair and scalp)
		# Whoever is standing there already isn't in the picture.
		for n: Node in get_nodes_in_group(&"people"):
			var p := n as Node3D
			if p and p != _stood:
				p.visible = p.global_position.distance_to(at) > 1.4 and p.global_position.distance_to(at + front * float(want[2])) > 0.8
	var sk := _stood.get(&"skeleton") as Skeleton3D
	var head := _stood.global_position + Vector3(0, 1.62, 0)
	if sk and sk.find_bone("head") >= 0:
		head = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head"))).origin + Vector3(0, 0.08, 0)
	cam.global_position = Vector3(head.x, at.y + float((load("res://config/player_tuning.tres") as Resource).get(&"stand_eye_height")), head.z) \
			+ front * float(want[2])
	cam.look_at(head, Vector3.UP)
	# (his face the frame's middle, not a third of its height: a portrait's lens at talking distance)
	cam.fov = float(want[3]) if want.size() > 3 else (40.0 if float(want[2]) < 2.0 else 30.0)
	var lit: Array[String] = []
	for l: Node in _stood.find_children("*", "OmniLight3D", true, false):
		if (l as Node3D).is_visible_in_tree():
			lit.append("%s %.3f" % [l.name, (l as OmniLight3D).light_energy])
	print("%s: %s at %s, his own lights: %s" % [view, STOOD_ID, building.to_local(at), ", ".join(lit)])
	return true
