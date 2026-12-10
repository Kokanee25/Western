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
## `shadows.bar`: the two on the bar shade (1) or not (0). Unnamed, each lamp's as built. `shadows.halves`: those
## lamps' shadows in two passes (OilLamp.shadow_halves) for six. `hung.energy`/`hung.reach`: x the hung lamps' own.
##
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
	# (#1838 moon options) the bar room's front corner: the front windows on the left, the side street's windows on
	# the right (the moon comes in by those at 03:00, onto the floor where Earl and the drifter stand).
	"moon_corner": [Vector3(6.6, 2.0, 12.8), Vector3(10.0, 1.1, 3.2), 62.0, 3.0],
	# The period grades' sheet (#1746): Main Street at golden hour from the east (street_dusk's camera at
	# 17.6), and a man close up in the bar room at night (the camera put in front of the man nearest the
	# bar's middle: `man_close`, its numbers unused).
	"street_golden": [Vector3(-14.0, 1.7, -12.0), Vector3(8.2, 7.6, 0.0), 54.0, 17.6],
	"man_close": [Vector3(10.74, 2.6, 2.6), Vector3(4.05, 2.6, 10.5), 45.0, 21.5],
}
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
## --freeze-people (#1838 options): the room's people as they stand at 21:30, held there (their minds and bodies
## stopped) while the clock moves on: the 03:00 moon with Earl and the drifter still in its light.
var freeze_people := false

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
		elif a == "--freeze-people":
			freeze_people = true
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
	if freeze_people:
		# (#1838 options) Earl and the drifter kept where they stand at 21:30, by the side street's windows, off
		# their day (FolkRoster.seize, as the acts take a man): at 03:00 they'd have gone home.
		var vf = get_first_node_in_group(&"valley_folk")
		var spots := {&"earl": [Vector3(10.3, 0.95, 7.1), Vector3(8.6, 0.95, 7.5)], &"drifter": [Vector3(8.6, 0.95, 7.5), Vector3(10.3, 0.95, 7.1)]}
		for id: StringName in spots:
			var at: Vector3 = building.to_global(spots[id][0])
			var man = vf.roster.seize(id, at, building.to_global(spots[id][1])) if vf else null
			print("held %s: %s" % [id, man != null])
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
				clock.set_time(_var_hour if _var_hour >= 0.0 else (hour if hour >= 0.0 else float(view[3])))
			_set_look()
			_moon_extras(building, clock)
			cam.global_position = building.to_global(view[0])
			cam.look_at(building.to_global(view[1]), Vector3.UP)
			cam.fov = float(view[2])
			if v == "man_close" and not _frame_man(building, cam):
				continue
			var drawn = building.get(&"curtain")
			if drawn:
				drawn.set_open(view.size() > 4 and bool(view[4]), true)
			# (the look re-blends after a clock jump: a frame is ~15 s under lavapipe here, so a few do)
			for i in 14:
				await process_frame
			_set_look()  # (#1801: again, over the re-blend those frames made)
			_moon_extras(building, clock)
			await create_timer(5.0).timeout
			# The lamps' bounces cast (RoomLight: a few a tick, the valley's in one queue, #1615).
			await load("res://src/render/room_light.gd").settle(self)
			for i in 4:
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
				for i in n:
					if i == n / 2:
						root.get_node(^"Events").shot_fired.emit(cam.global_position + cam.global_basis.x * 0.6, -cam.global_basis.z, null)
					await process_frame
					vp.get_texture().get_image().save_png("%s/frame_%04d.png" % [film, i])
				print("filmed %d frames to %s" % [n, film])
				quit()
				return
			var path := "%s/%s%s.png" % [out_dir, v, suffix]
			vp.get_texture().get_image().save_png(path)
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
	_var_hour = -1.0
	_proj = 0.0
	_moon_rgb = 0
	var st: Variant = load("res://src/render/sun_shafts.gd")
	if st.only_inward != Vector3.ZERO or not _tune_before.is_empty():
		st.only_inward = Vector3.ZERO
		for prop: String in _tune_before:
			st.tune().set(prop, _tune_before[prop])
		_tune_before.clear()
		_shafts_redo()
	var shafts: Variant = load("res://src/render/sun_shafts.gd")
	if shafts.tune().moon_gaps:  # (#1838) back to the default before this variant's
		shafts.tune().moon_gaps = false
		if shafts.find(self):
			shafts.find(self).redo()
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
		elif k == "hour":
			_var_hour = v  # (#1838 options) this variant's hour
		elif k == "proj":
			_proj = v  # (#1838 options) window-frame projector spots along the moon, this energy at a full moon's
		elif k == "moon_rgb":
			_moon_rgb = int(v)
		elif k == "side_only":
			# (#1838 options) only the apertures of the wall facing this way (building space): 1 the side street's
			load("res://src/render/sun_shafts.gd").only_inward = Vector3.LEFT if v == 1.0 else Vector3.ZERO
			_shafts_redo()
		elif k.begins_with("shaft."):
			var t: Resource = load("res://src/render/sun_shafts.gd").tune()
			var prop := k.substr(6)
			if not _tune_before.has(prop):
				_tune_before[prop] = t.get(prop)
			t.set(prop, int(v) if typeof(t.get(prop)) == TYPE_INT else v)
			_shafts_redo()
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
func _frame_man(building: Node3D, cam: Camera3D) -> bool:
	var mid := building.to_global(Vector3(5.0, 0.95, 6.0))
	var best: Node3D = null
	for n: Node in get_nodes_in_group(&"people"):
		var p := n as Node3D
		if p and p.is_visible_in_tree() and p.global_position.distance_to(mid) < 12.0:
			if best == null or p.global_position.distance_to(mid) < best.global_position.distance_to(mid):
				best = p
			if p.name == &"Barkeep":  # (he stays behind his bar; the townsfolk walk off during the settle)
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
	print("man_close: %s at %s" % [best.name, best.global_position])
	return true


# --- #1838 moon options (an experiment: not for the game as it is) -----------------------------------

var _var_hour := -1.0
var _proj := 0.0
var _moon_rgb := 0
var _tune_before := {}
var _moon_colour_was: Variant = null
## The moon's colour by `moon_rgb`: 0 as now, 1 soft grey-blue, 2 a cooler blue, 3 a touch of green-blue.
const MOON_RGB := [Color(0.55, 0.65, 1.0), Color(0.72, 0.78, 0.92), Color(0.45, 0.57, 1.0), Color(0.55, 0.76, 0.9)]


func _shafts_redo() -> void:
	var ss: Variant = load("res://src/render/sun_shafts.gd").find(self)
	if ss:
		ss.redo()


func _moon_extras(building: Node3D, clock: Node) -> void:
	if clock == null or clock.moon == null:
		return
	var moon: DirectionalLight3D = clock.moon
	if _moon_colour_was == null:
		_moon_colour_was = clock.config.moon_color
	var c: Color = MOON_RGB[_moon_rgb] if _moon_rgb > 0 else _moon_colour_was
	clock.config.moon_color = c
	moon.light_color = c
	_projectors(building, moon)


## Window-frame projectors: a shadowless spot far out along the moon behind each ground-floor window the moon
## shines in at, its cone just covering the window, its texture the window seen from the spot (frame, meeting
## rail, the sashes' middle bar), so the light lands in the window's shape. Its energy x the moon's (a crescent dims it).
func _projectors(building: Node3D, moon: DirectionalLight3D) -> void:
	for n in building.get_children():
		if n.name.begins_with("MoonProjector"):
			building.remove_child(n)
			n.free()
	if _proj <= 0.0 or not moon.visible:
		return
	var room: Variant = load("res://src/render/room_light.gd").find(self)
	if room == null:
		return
	var l := -moon.global_basis.z
	var xf := building.global_transform
	var count := 0
	for o: Dictionary in room.openings_of(building):
		if o.kind != &"window":
			continue
		var w: Dictionary = o.get("frame", {})
		if w.is_empty():
			continue
		var rect: Rect2 = o.rect
		if rect.position.y > 4.0:
			continue
		var inward: Vector3 = (xf.basis * (w.inward as Vector3)).normalized()
		if l.dot(inward) < 0.3:
			continue  # (none at a graze: one front window 4 degrees off the moon smeared down the floor)
		var along: Vector3 = xf.basis * (w.along as Vector3)
		var origin: Vector3 = xf * (w.origin as Vector3)
		var corner := origin + along * rect.position.x + Vector3.UP * rect.position.y
		var cen := corner + along * rect.size.x * 0.5 + Vector3.UP * rect.size.y * 0.5
		var dist := 14.0
		var at := cen - l * dist
		var basis := Basis.looking_at(l, Vector3.UP if absf(l.y) < 0.95 else Vector3.BACK)
		var half := 0.0
		for cx in [0.0, 1.0]:
			for cy in [0.0, 1.0]:
				var p: Vector3 = corner + along * rect.size.x * cx + Vector3.UP * rect.size.y * cy
				half = maxf(half, l.angle_to(p - at))
		half *= 1.08
		var tex := _window_texture(at, basis, half, corner, along, rect.size, inward)
		var s := SpotLight3D.new()
		s.name = "MoonProjector%d" % count
		count += 1
		building.add_child(s)
		s.global_transform = Transform3D(basis, at)
		s.spot_angle = rad_to_deg(half)
		s.spot_angle_attenuation = 0.05
		s.spot_range = dist + 9.0
		s.spot_attenuation = 0.0
		# (a projector texture is only drawn with the light's shadow on; the shadow also keeps it to the opening:
		# a shadowed light a window, its cost on the sheet)
		s.shadow_enabled = true
		s.shadow_caster_mask = Layers.ALL_BUT_WALLS
		s.light_specular = 0.1
		s.light_color = moon.light_color
		s.light_energy = _proj * moon.light_energy / 0.65
		s.light_projector = tex
	print("  moon projectors: %d (energy %.2f)" % [count, _proj * moon.light_energy / 0.65])


## The window as the spot sees it: each texel's ray onto the window's plane, lit inside its panes.
static func _window_texture(at: Vector3, basis: Basis, half: float, corner: Vector3, along: Vector3, size: Vector2, inward: Vector3) -> ImageTexture:
	const N := 256
	var img := Image.create(N, N, false, Image.FORMAT_L8)
	var t := tan(half)
	var bar := 0.045  # the frame and the bars, metres
	for j in N:
		for i in N:
			var sx := (i + 0.5) / N * 2.0 - 1.0
			var sy := 1.0 - (j + 0.5) / N * 2.0
			var d: Vector3 = basis * Vector3(sx * t, sy * t, -1.0)
			var den := d.dot(inward)
			var v := 0.0
			if absf(den) > 1e-5:
				var k := (corner - at).dot(inward) / den
				var p := at + d * k - corner
				var fx := p.dot(along) / along.length_squared()
				var fy := p.y
				if fx > bar and fx < size.x - bar and fy > bar and fy < size.y - bar \
						and absf(fx - size.x * 0.5) > bar * 0.5 and absf(fy - size.y * 0.5) > bar * 0.6:
					v = 1.0
			img.set_pixel(i, j, Color(v, v, v))
	return ImageTexture.create_from_image(img)
