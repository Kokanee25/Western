extends SceneTree
## The fixed views (the goldens, the visual checks, the judge's shots): the valley in the game's own
## look, each view in its own region of it (#1615, ValleyRegion: only what stands near is built, so a
## lavapipe render fits ~9-12 GB). The old test street is retired (#1753): nothing here loads it.
##
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 60 -s res://tools/screenshots.gd -- --out=DIR \
##       [--only=a,b] [--variants=A.json,B.json] [--model=NAME] [--man-dist=M] [--region=all|place[,r]] \
##       [--global=name:v,...] [--suffix=_b] [--size=WxH] [--stall=N] [--drawn=N] [--pad=N]
##
## Drawn only when it counts (docs/briefs/golden-gate.md, #2163): the world isn't drawn through the load or a
## view's waits (lavapipe draws a frame in seconds; a view's waits were some 240 of them); then DRAWN frames are drawn
## (FSR2's history, the fog's, the atlases, the probes) and the mean of the next MEAN is saved: a whole cycle of
## FSR2's jitter, so the picture doesn't hang on which phase the save lands on. Under `--fixed-fps 60` (the
## gate's pace: golden_check.py starts it so) a frame is 1/60 s of game time however long it takes, the waits are
## counted in frames, and each view is staged at its own frame of its lot's run (PAD frames a load, SLOT a
## view, by its place in VIEWS: whatever the load took and whichever views --only left out), so the clouds, the
## lamps' flicker and everything else that moves by game time stand where they stood in its golden. A view
## reached after its frame is LATE (said, and in <out>/frames.json, where golden_check.py fails it). Without
## --fixed-fps the waits are in seconds and no frame is kept to (the judge's shots, a lab's).
## --stall=N idles N frames more after each load (the gate's own test: the pictures must not change);
## --drawn=N draws that many frames before the mean (its other test: nothing still settling at DRAWN).
## --prof: where the undrawn frames go, by system (Prof's timers), printed for each wait.
## --singles: each of a view's eight frames saved too (<out>/singles/<view>_<k>.png): what still moves in them.
##
## --only=a,b renders every view whose name contains a or b. A building's views share one load of
## the valley in its region (~25 min under lavapipe, then a few minutes a view; ~12.5 GB: one run at a
## time); a building's next load is fresh (--fresh is accepted for the old callers). --region=
## overrides the region (all: the whole valley, ~15 GB: over a 16 GB box without swap). --variants: after the view's own render each LookPreset file applied in
## turn and saved again as <view>_<file's name>.png. --model: the man's body in the man views
## (ShotMatch.model's default). Untyped where it names game classes: -s scripts compile before the
## autoloads exist.
##
## A view: [name, hour, lot, camera, look at, fov, setup(, region)]: `region` (`lot,radius`, #2081) loads that view
## in its own region, apart from its lot's others (the hotel's front: its 60 m region is over 15 GB under lavapipe). `lot` is a valley lot or place with a spec
## building (`saloon` is saloon B, `general_store`, `undertaker`, `church`, `hotel`): the camera and
## the point it looks at are in that building's space (x along its front from its east corner, z back
## from the street, y over the street edge's ground), so a view moves with its building. The street
## views stand in a building's space too, out in Main Street (its middle is ~10 m in front of a north
## lot). `setup` "man": a man (the Studio's, --model) stands `man_dist` m along the view's line, on
## the ground or floor there, and the camera looks at his face.

const VIEWS := [
	# Main Street: west of saloon B looking east down the street at golden hour (the north fronts
	# lit by the low sun behind you); at night from east of it looking west (its lamps, the hotel's);
	# in the morning from the store looking east into the sun.
	["street_golden_hour", 17.6, "saloon", Vector3(34.0, 1.7, -11.0), Vector3(-40.0, 3.0, -8.0), 62.0, "", "saloon,30"],
	["street_night", 23.0, "saloon", Vector3(-22.0, 1.7, -9.0), Vector3(40.0, 3.0, -6.0), 62.0, "", "saloon,30"],
	["street_morning", 7.0, "general_store", Vector3(26.0, 1.7, -11.0), Vector3(-40.0, 3.0, -8.0), 62.0, ""],
	# Saloon B (the building lab's saloon_b views): its front at dusk, the bar room by lamp.
	["saloon_front_dusk", 19.0, "saloon", Vector3(9.4, 2.4, -19.0), Vector3(9.4, 4.6, 0.0), 58.0, "", "saloon,30"],
	# (#2163: from behind the bar's near end, z 9.9; at 12.3 the camera stood inside the stage main added in #1917.)
	["saloon_night", 21.5, "saloon", Vector3(1.2, 2.65, 9.9), Vector3(8.34, 2.4, 3.5), 72.0, "", "saloon,30"],
	# The general store (the store lab's views): its front at noon, the shop by day and by lamp (#2163: from the
	# entry into the west half; the old place, in the street door, looked into the end of the party wall, #1995).
	["store_front_noon", 12.0, "general_store", Vector3(8.4, 1.75, -17.0), Vector3(8.4, 5.2, 0.0), 52.0, ""],
	["inside_store_afternoon", 16.0, "general_store", Vector3(9.6, 2.75, 3.0), Vector3(14.0, 2.3, 10.0), 72.0, ""],
	["inside_store_night", 22.0, "general_store", Vector3(9.6, 2.75, 3.0), Vector3(14.0, 2.3, 10.0), 72.0, ""],
	# The undertaker's (his lab's front and showroom).
	["undertaker_front", 17.0, "undertaker", Vector3(6.5, 1.7, -16.0), Vector3(6.1, 3.6, 0.0), 58.0, ""],
	["undertaker_showroom", 15.0, "undertaker", Vector3(11.6, 2.75, 5.7), Vector3(8.0, 1.6, 0.6), 72.0, ""],
	# The church (its lab's front and nave).
	["church_front", 17.0, "church", Vector3(4.265, 3.0, -30.0), Vector3(4.265, 6.2, 0.0), 50.0, ""],
	["church_nave", 14.0, "church", Vector3(4.265, 2.4, 1.0), Vector3(4.265, 2.6, 13.0), 72.0, ""],
	# The hotel (#2081, on its lot): its front from across Main Street by an afternoon sun and by its
	# lamps, the lobby by lamp through the arch to the stair, the dining room laid for supper, room 6
	# (a back guest room, dressed from the kit) by day.
	["hotel_front_day", 15.5, "hotel", Vector3(15.5, 1.7, -15.5), Vector3(12.0, 4.6, 0.0), 64.0, "", "hotel,40"],
	["hotel_front_night", 21.5, "hotel", Vector3(15.5, 1.7, -15.5), Vector3(12.0, 4.6, 0.0), 64.0, "", "hotel,40"],
	["hotel_lobby", 20.5, "hotel", Vector3(9.6, 2.35, 0.75), Vector3(15.2, 2.3, 7.9), 72.0, ""],
	["hotel_dining", 18.5, "hotel", Vector3(9.1, 2.4, 14.75), Vector3(1.0, 1.4, 9.3), 72.0, ""],
	["hotel_room", 16.0, "hotel", Vector3(20.55, 6.45, 9.0), Vector3(23.6, 5.4, 13.5), 72.0, ""],
	# A man close: in Main Street before saloon B at golden hour (the sun behind you), and in its
	# bar room by lamp at night.
	["close_man_golden", 17.6, "saloon", Vector3(16.0, 1.65, -13.0), Vector3(8.0, 1.6, -7.0), 34.0, "man", "saloon,30"],
	["close_man_night", 21.5, "saloon", Vector3(1.2, 2.6, 9.9), Vector3(8.34, 2.55, 3.5), 34.0, "man", "saloon,30"],
]

## --man-dist=M: the man views' man this far along the view's line (m).
var man_dist := 3.0

## The gate's frames (docs/briefs/golden-gate.md). A load ends well inside PAD frames (a region's is about 40:
## it is built in one; a lot's second load follows 150 drawn frames that let the first go), and a view's waits
## inside SLOT (40 + 60 for its man + 340 + RoomLight's settle, 900 at its most, + DRAWN + MEAN).
const PAD := 600
const SLOT := 1500
const DRAWN := 40
const MEAN := 8
## A view's last drawn frames and its mean's are of a world standing still (the tree paused): the mean is of the
## anti-aliasing's eight jitters, not of a man's sway or a horse's head across them (a man three metres off
## moved four pixels in the eight, and was doubled in the mean).
const STILL := 8

## Run with --fixed-fps (the gate's pace): the waits in frames, each view at its own frame.
var _fixed := false
var _pad := PAD
var _drawn := DRAWN
var _stall := 0
## view -> {frame, due, late, drawn}: written to <out>/frames.json as each view is saved.
var _frames := {}
var _mean_s := 0.0
var _vp: SubViewport
var _prof := false
## The still spans (STILL + MEAN frames each) spent since the load: one a view shot, and one for each view of
## this load that wasn't asked for, so a view rendered by itself has ticked as often as in its lot's whole run.
var _stills := 0
var _singles := false
var _kept: Array[PackedByteArray] = []
var _kept_size := Vector2i.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://screenshots"
	var only := ""
	var variants := PackedStringArray()
	var suffix := ""
	var size := Vector2i(1280, 720)
	var globals_after := {}
	# (The engine keeps --fixed-fps to itself: told by the frames' own step, exactly 1/60 s whatever they took.)
	_fixed = true
	for i in 4:
		await process_frame
		if absf(root.get_process_delta_time() - 1.0 / 60.0) > 1e-9:
			_fixed = false
	if not _fixed:
		push_warning("screenshots.gd: run without --fixed-fps 60: not the gate's pace (a golden is rendered with it; tools/golden_check.py does)")
	# Nothing drawn through the load (the valley is built in a frame or two): after it the world's own viewport
	# is what is switched off through the waits (`_world`), a view's last frames only drawn (_view, _shot).
	RenderingServer.render_loop_enabled = false
	var settings = root.get_node(^"Settings")
	settings.autosave = false
	settings.set_world(&"valley")
	# Neither the town's folk (they walk their day: two renders of a view would differ; the man views
	# bring their own man) nor the railway (behind the north side's lots, ~1.7 GB under lavapipe) are
	# built for the fixed views: what's left of a region fits a 16 GB runner.
	load("res://src/people/valley_folk.gd").folk_default = false
	load("res://src/world/valley_world.gd").railway_default = false
	# The talking men's faces at rest in the fixed views, as their goldens (FaceLife; --face-life: alive).
	# (By path: naming it compiles FaceLife, which uses the Events autoload, before the autoloads exist.)
	load("res://src/bodies/face_life.gd").enabled = OS.get_cmdline_user_args().has("--face-life")
	load("res://src/bodies/line_gesture.gd").enabled = OS.get_cmdline_user_args().has("--face-life")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
		elif arg.begins_with("--only="):
			only = arg.substr(7)
		elif arg.begins_with("--man-dist="):
			man_dist = float(arg.substr(11))
		elif arg.begins_with("--model="):
			load("res://src/art/shot_match.gd").model = StringName(arg.substr(8))
		elif arg.begins_with("--variants="):
			variants = arg.substr(11).split(",")
		elif arg.begins_with("--suffix="):
			suffix = arg.substr(9)
		elif arg.begins_with("--size="):
			var wh := arg.substr(7).split("x")
			size = Vector2i(int(wh[0]), int(wh[1]))
		# Any shader global for this run (after the look's own): --global=block_soft:0.5,light_bands:12
		elif arg.begins_with("--global="):
			for kv in arg.substr(9).split(","):
				var parts := kv.split(":")
				if parts.size() == 2:
					globals_after[StringName(parts[0])] = float(parts[1])
		elif arg.begins_with("--stall="):
			_stall = int(arg.substr(8))
		elif arg.begins_with("--drawn="):
			_drawn = maxi(int(arg.substr(8)), 1)
		elif arg.begins_with("--pad="):
			_pad = int(arg.substr(6))
		elif arg == "--singles":
			_singles = true
		elif arg == "--prof":
			_prof = true
			load("res://src/debug/prof.gd").on = true
		elif arg in ["--fresh", "--painted", "--real", "--face-life"] or arg.begins_with("--region="):
			pass
		else:
			push_warning("screenshots.gd: %s isn't a valley views flag (the old street's trials are retired, #1753)" % arg)
	DirAccess.make_dir_recursive_absolute(out)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var todo: Array = VIEWS.filter(func(v: Array) -> bool:
		return only == "" or Array(only.split(",")).any(func(o: String) -> bool: return String(v[0]).contains(o)))
	# A load a building: its views in one valley (a lavapipe load of a region is most of a view's
	# ~25 min; a fresh load a view put the set past the nightly's limit).
	var by_lot := {}
	for v: Array in todo:
		# An 8th field (#2081): the view's own region (`lot,radius`), loaded apart from its lot's others.
		var key := String(v[2]) + ("|" + String(v[7]) if v.size() > 7 else "")
		(by_lot.get_or_add(key, []) as Array).append(v)
	var groups: Array = by_lot.values()
	var main: Node = null
	var lot_now := ""
	var epoch := 0  # (the frame this lot's run began at: 0 for the process's first, as golden_check.py runs a lot)
	for group: Array in groups:
		if main != null:
			main.queue_free()
			# The renderer lets go of a freed scene some frames later (frames of an empty window).
			for _i in 150:
				await process_frame
			RenderingServer.render_loop_enabled = false
		if String(group[0][2]) != lot_now:
			epoch = 0 if lot_now == "" else Engine.get_process_frames()
			lot_now = String(group[0][2])
		_region_for(group)
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		_vp = main.get_node(^"GameViewport")
		_world(false)
		RenderingServer.render_loop_enabled = true
		for k: StringName in globals_after:
			RenderingServer.global_shader_parameter_set(k, globals_after[k])
		var vp := await _ready_valley(main, String(group[0][2]), size)
		if vp == null:
			quit(1)
			return
		print("loaded %s by frame %d" % [lot_now, Engine.get_process_frames() - epoch])
		_stills = 0
		for _i in _stall:
			await process_frame
		for v: Array in group:
			var name := String(v[0]) + suffix
			var due := epoch + view_frame(v, _pad)
			var late := false
			if _fixed and _pad > 0:
				late = Engine.get_process_frames() > due
				if late:
					push_error("screenshots.gd: LATE: %s is staged at frame %d, after its own (%d): the load or the views before it ran past PAD or SLOT" % [name, Engine.get_process_frames() - epoch, due - epoch])
				# (the still frames of this load's views that weren't asked for: its own ticks as in the whole run)
				var owed := (views_before(v) - _stills) * (STILL + MEAN)
				if owed > 0:
					paused = true
					for _i in owed:
						await process_frame
					paused = false
					_stills = views_before(v)
				await _idle(due - Engine.get_process_frames())
				# (to the frame itself: an await can come back a frame short of the count asked)
				while Engine.get_process_frames() < due:
					await process_frame
			var staged := Engine.get_process_frames() - epoch
			var t0 := Time.get_ticks_msec()
			await _view(v)
			var t1 := Time.get_ticks_msec()
			(await _shot(vp)).save_png("%s/%s.png" % [out, name])
			if _singles:
				DirAccess.make_dir_recursive_absolute("%s/singles" % out)
				for k in _kept.size():
					Image.create_from_data(_kept_size.x, _kept_size.y, false, Image.FORMAT_RGB8, _kept[k]).save_png(
							"%s/singles/%s_%d.png" % [out, name, k])
			print("%s: waits %.0f s (%d frames), drawn and saved %.0f s (the mean %.0f s)" % [name, (t1 - t0) / 1000.0,
					Engine.get_process_frames() - epoch - staged - _drawn - MEAN, (Time.get_ticks_msec() - t1) / 1000.0, _mean_s])
			_frames[name] = {"frame": staged, "due": due - epoch, "late": late, "saved": Engine.get_process_frames() - epoch,
					"drawn": _drawn + MEAN, "fixed": _fixed}
			var f := FileAccess.open("%s/frames.json" % out, FileAccess.WRITE)
			f.store_string(JSON.stringify(_frames, " "))
			f.close()
			print("saved %s (staged at frame %d, saved at %d)" % [name, staged, Engine.get_process_frames() - epoch])
			print(load("res://src/world/valley_region.gd").memory_line(name))
			for path in variants:
				var looks: Variant = load("res://src/render/light_looks.gd")
				var preset: Variant = load("res://src/debug/look_preset.gd")
				looks.blend(self, looks.night_share(self))
				var file: Dictionary = preset.load_file(path)
				var missed: PackedStringArray = preset.apply(self, file)
				for i in int(file.get("frames", 8)):
					await process_frame
				await load("res://src/render/room_light.gd").settle(self)
				for i in 4:
					await process_frame
				(await _shot(vp)).save_png("%s/%s_%s.png" % [out, name, path.get_file().get_basename()])
				print("saved ", name, " ", path, "" if missed.is_empty() else " (not here: %s)" % ", ".join(missed))
			if not variants.is_empty():
				# The game's light back for the next view.
				var looks: Variant = load("res://src/render/light_looks.gd")
				looks.blend(self, looks.night_share(self))
			# Its pictures are saved: the world goes undrawn again until the next view's last frames.
			_world(false)
	quit()


## How many views of its own load (its lot's and its region's) come before a view in VIEWS.
static func views_before(v: Array) -> int:
	var key := String(v[7]) if v.size() > 7 else ""
	var n := 0
	for w: Array in VIEWS:
		if String(w[0]) == String(v[0]):
			break
		if String(w[2]) == String(v[2]) and (String(w[7]) if w.size() > 7 else "") == key:
			n += 1
	return n


## The frame of its lot's run a view is staged at (--fixed-fps): PAD a load up to and with its own (its lot's
## regions in VIEWS' order), SLOT a view of the lot before it. By VIEWS alone, so a view rendered by itself
## stands at the frame it has in its lot's whole run.
static func view_frame(v: Array, pad := PAD) -> int:
	var keys: Array = []
	var before := 0
	var load_at := 0
	for w: Array in VIEWS:
		if String(w[2]) != String(v[2]):
			continue
		var key := String(w[7]) if w.size() > 7 else ""
		if not keys.has(key):
			keys.append(key)
		if String(w[0]) == String(v[0]):
			load_at = keys.find(key)
			break
		before += 1
	return pad * (load_at + 1) + SLOT * before


## The world drawn or not: its viewport's own switch. The window's frames go on either way, empty (a frame
## with nothing in it costs lavapipe little, and the renderer's queues turn with them: with the whole render
## loop off, tried first, every upload stalled on the frame that never came, 0.3 to 2 s a frame of the waits).
func _world(drawn: bool) -> void:
	if is_instance_valid(_vp):
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if drawn else SubViewport.UPDATE_DISABLED


## `frames` frames passed, the world not drawn (a view's waits). --prof: where they went, by system (Prof's own
## timers, ms a frame, the biggest first) and all told.
func _idle(frames: int) -> void:
	var prof: Variant = load("res://src/debug/prof.gd") if _prof else null
	var before: Dictionary = (prof._sum as Dictionary).duplicate() if prof else {}
	var t := Time.get_ticks_msec()
	for i in frames:
		await process_frame
	if prof and frames > 0:
		var rows: Array = []
		for k: StringName in prof._sum:
			rows.append([(int(prof._sum[k]) - int(before.get(k, 0))) / 1000.0 / frames, k])
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print("  %d frames undrawn, %.0f ms a frame: %s" % [frames, float(Time.get_ticks_msec() - t) / frames,
				", ".join(rows.slice(0, 10).map(func(r: Array) -> String: return "%s %.1f" % [r[1], r[0]]))])


## The view's picture: `_drawn` frames drawn, then the mean of the next MEAN (a whole cycle of FSR2's jitter).
## Drawing stays on after it for a variant's frames; the view's loop turns it off once they are saved.
func _shot(vp: SubViewport) -> Image:
	_world(true)
	var took := PackedFloat32Array()
	var t_last := Time.get_ticks_msec()
	for i in _drawn:
		if i == maxi(_drawn - STILL, 0):
			paused = true  # (the world stands still from here to the last of the mean's frames)
		await process_frame
		took.append((Time.get_ticks_msec() - t_last) / 1000.0)
		t_last = Time.get_ticks_msec()
	# (how long the drawn frames took: the first few carry the pipelines' and the probes' first use)
	var head := Array(took.slice(0, 6)).map(func(x: float) -> String: return "%.1f" % x)
	var rest := took.slice(6)
	rest.sort()
	print("  drawn frames: first %s s, then median %.1f, most %.1f" % [" ".join(head), rest[rest.size() / 2] if rest.size() else 0.0,
			rest[-1] if rest.size() else 0.0])
	var shots: Array[PackedByteArray] = []
	var size := Vector2i.ZERO
	for k in MEAN:
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		size = img.get_size()
		shots.append(img.get_data())
	paused = false
	_stills += 1
	_kept = shots if _singles else ([] as Array[PackedByteArray])
	_kept_size = size
	var t := Time.get_ticks_msec()
	var mean := mean_bytes(shots)
	_mean_s = (Time.get_ticks_msec() - t) / 1000.0
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGB8, mean)


## The mean of same-sized byte arrays, each byte rounded to the nearest.
static func mean_bytes(shots: Array[PackedByteArray]) -> PackedByteArray:
	var n := shots.size()
	if n == 0:
		return PackedByteArray()
	if n == 1:
		return shots[0]
	var out := PackedByteArray()
	out.resize(shots[0].size())
	var half := n / 2
	for i in out.size():
		var t := half
		for s: PackedByteArray in shots:
			t += s[i]
		out[i] = t / n
	return out


## A building's views' region (#1615): the command line's --region= if given, else ValleyRegion.for_render
## of the views' building with their cameras (30 m when every one is inside its walls, 60 m when not).
func _region_for(group: Array) -> void:
	var region: Variant = load("res://src/world/valley_region.gd")
	if (group[0] as Array).size() > 7 and not region.from_args():
		region.set_from(String(group[0][7]))
		return
	var cams := []
	for v: Array in group:
		cams.append(v[3])
	region.for_render(String(group[0][2]), cams)


var _valley: Node3D
var _building: Node3D
var _clock: Node
var _cam: Camera3D
var _man: Node3D


## The loaded valley made ready for its views: the player parked out of sight and still, the map's
## posts and names hidden, the clock stopped, any man about hidden and still, a camera with the
## player's eye's look. The viewport, or null.
func _ready_valley(main: Node, lot: String, size: Vector2i) -> SubViewport:
	var overlay := main.get_node_or_null(^"DebugOverlay") as CanvasLayer
	if overlay:
		overlay.visible = false
	var vp: SubViewport = main.get_node(^"GameViewport")
	vp.size = size
	_valley = main.find_child("Valley", true, false)
	if _valley == null:
		push_error("screenshots.gd: no valley loaded")
		return null
	_building = _valley.get(&"buildings").get(lot)
	if _building == null:
		push_error("screenshots.gd: no building on %s in this region of the valley" % lot)
		return null
	var player = _valley.get_node_or_null(^"Player")
	var eye: Camera3D = player.camera if player else null
	if player:
		player.input_enabled = false
		for w in player.get(&"weapons"):
			w.visible = false
		player.global_position = Vector3(0, -50, 0)
		player.set_physics_process(false)
		# The people tick as they do near you, every tick: by his distance to the parked player a man three
		# metres from the camera was the far band's, ticked every fourth or eighth, and stood in two places
		# in a view's eight frames (the close views' man doubled in their mean, #2163).
		root.get_node(^"Settings").people_bands = false
	# The valley's place names and posts are a map's, not the picture's.
	for n in _valley.find_children("*", "Label3D", true, false) + _valley.find_children("Posts", "MultiMeshInstance3D", true, false):
		n.visible = false
	_clock = _valley.find_child("DayCycle", true, false)
	if _clock:
		_clock.set_physics_process(false)
		# The fixed views keep the fixed arc and the full moon their goldens were made under (#1832:
		# the game's sky is the real 1882 one by the date; a view's hour is the look's, art re-picks them).
		_clock.set(&"calendar_sky", false)
	# Any man about (the folk aren't built): out of the fixed views, so two renders agree.
	for n in _valley.find_children("*", "Node3D", true, false):
		if n.get_script() and String(n.get_script().resource_path).ends_with("human_body.gd"):
			n.visible = false
			n.process_mode = Node.PROCESS_MODE_DISABLED
	_cam = Camera3D.new()
	_cam.name = "ViewCamera"
	if eye:
		_cam.attributes = eye.attributes
		_cam.cull_mask = eye.cull_mask & ~load("res://src/bodies/layers.gd").VIS_HELD
		_cam.near = eye.near
	_cam.far = 900.0
	_valley.add_child(_cam)
	_cam.current = true
	for i in 40:
		await physics_frame
	return vp


## One view staged: the clock at its hour, the camera at its place, its man if it has one; then the
## look's blend, the probes and the lamps waited out, undrawn (`_shot` then draws it).
func _view(v: Array) -> void:
	if _man:
		_man.queue_free()
		_man = null
	if _clock:
		_clock.set_time(float(v[1]))
	_cam.fov = float(v[5])
	_cam.global_position = _building.to_global(v[3])
	_cam.look_at(_building.to_global(v[4]), Vector3.UP)
	# The world isn't drawn while it settles (`_shot` draws its last frames).
	_world(false)
	if _prof:
		await _idle(40)
	else:
		for i in 40:
			await physics_frame
	if String(v[6]) == "man":
		await _stand_man()
	# The clock's re-blend of the look after the jump (~5 s of game time: 300 frames at the gate's pace).
	await _idle(40)
	if _fixed:
		await _idle(300)
	else:
		await create_timer(5.0).timeout
	# The lamps' bounces cast (RoomLight: a few a tick, the valley's in one queue, #1615).
	await load("res://src/render/room_light.gd").settle(self)


## The man views' man (the Studio's, ShotMatch.model): stood on what's under the point `man_dist` m
## along the camera's line, facing it, and the camera aimed at his face.
func _stand_man() -> void:
	var cam := _cam
	var fwd := -cam.global_basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z).normalized()
	var at := cam.global_position + flat * man_dist
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 4.0)
	var hit: Dictionary = cam.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		at.y = hit.position.y
	var man = load("res://src/bodies/human_body.gd").new()
	man.name = "ViewMan"
	man.person_id = &"stranger"
	man.body_model = load("res://src/art/shot_match.gd").model
	man.rng_seed = 7
	_valley.add_child(man)
	_man = man
	man.global_position = at
	man.face(Vector3(cam.global_position.x, at.y, cam.global_position.z))
	man.set_pose(&"stand")
	for i in 60:
		await physics_frame
	var head: Vector3 = at + Vector3.UP * 1.62
	if man.skeleton:
		var b: int = man.skeleton.find_bone("head")
		if b >= 0:
			head = man.skeleton.global_transform * man.skeleton.get_bone_global_pose(b).origin + Vector3.UP * 0.08
	cam.look_at(head, Vector3.UP)
