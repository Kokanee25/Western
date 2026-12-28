extends TestCase
## The golden gate is drawn only when it counts (docs/briefs/golden-gate.md, #2163): tools/screenshots.gd draws
## nothing through the load and a view's waits, stages each view at its own frame of its lot's run and saves the
## mean of eight frames; tools/golden_check.py starts it on the fixed step and fails a view staged late, rendered
## off the step or not rendered. (The pictures themselves are the nightly's, .github/workflows/visual.yml.)

const SHOTS := "res://tools/screenshots.gd"
const CHECK := "res://tools/golden_check.py"


func test_the_mean_of_the_frames_is_each_bytes_mean_rounded() -> void:
	var s: Variant = load(SHOTS)
	var a := PackedByteArray([0, 10, 255, 7])
	var b := PackedByteArray([1, 20, 255, 8])
	var shots: Array[PackedByteArray] = [a, b]
	check_eq(s.mean_bytes(shots), PackedByteArray([1, 15, 255, 8]), "two frames: the mean, a half rounded up")
	var eight: Array[PackedByteArray] = []
	for k in 8:
		eight.append(PackedByteArray([k, 100 + (k % 2), 200]))
	check_eq(s.mean_bytes(eight), PackedByteArray([4, 101, 200]), "eight: 3.5 to 4, 100.5 to 101, a still byte as it is")
	var one: Array[PackedByteArray] = [a]
	check_eq(s.mean_bytes(one), a, "one frame is itself")
	check_eq(s.MEAN, 8, "a whole cycle of FSR2's jitter at native scale")


func test_each_view_has_its_own_frame_of_its_lots_run() -> void:
	var s: Variant = load(SHOTS)
	var seen := {}
	var last := {}
	var regions := {}
	for v: Array in s.VIEWS:
		var lot := String(v[2])
		var f: int = s.view_frame(v)
		check(not seen.has([lot, f]), "%s has a frame of its own (%d)" % [v[0], f])
		seen[[lot, f]] = true
		if last.has(lot):
			# (a view's waits fit its slot; a second region's load fits its pad)
			check(f - int(last[lot]) >= s.SLOT, "%s is staged at least a slot after the view before it" % v[0])
		else:
			check_eq(f, s.PAD, "%s, its lot's first, is staged a pad after the start" % v[0])
		last[lot] = f
		var key := String(v[7]) if v.size() > 7 else ""
		if not regions.has(lot):
			regions[lot] = [key]
		elif (regions[lot] as Array)[-1] != key:
			check(not (regions[lot] as Array).has(key), "%s's region is loaded once: its views stand together in VIEWS" % v[0])
			(regions[lot] as Array).append(key)
	# The hotel's two loads: its rooms' first view is a pad and two slots after its front's first.
	var by_name := {}
	for v: Array in s.VIEWS:
		by_name[String(v[0])] = v
	if by_name.has("hotel_front_day") and by_name.has("hotel_lobby"):
		check_eq(s.view_frame(by_name["hotel_lobby"]) - s.view_frame(by_name["hotel_front_day"]), s.PAD + 2 * s.SLOT,
				"a lot's second region has a load's pad of its own")
	check_eq(s.view_frame(s.VIEWS[1], 500), 500 + (s.SLOT if String(s.VIEWS[1][2]) == String(s.VIEWS[0][2]) else 0), "--pad= moves it")
	check(s.SLOT >= 40 + 60 + 40 + 300 + 900 + s.DRAWN + s.MEAN, "a slot holds a view's longest waits (RoomLight's settle at its most)")
	# A view rendered by itself stands still for the views of its load before it: its world has ticked as in the whole run.
	var counted := {}
	for v: Array in s.VIEWS:
		var load_key := [String(v[2]), String(v[7]) if v.size() > 7 else ""]
		check_eq(s.views_before(v), int(counted.get(load_key, 0)), "%s: the views of its own load before it" % v[0])
		counted[load_key] = int(counted.get(load_key, 0)) + 1
	check(s.STILL >= 1 and s.STILL < s.DRAWN, "the world moves, drawn, before it stands still for the mean")


func test_the_gate_keeps_its_pace() -> void:
	var shots := FileAccess.get_file_as_string(SHOTS)
	check(shots.contains("SubViewport.UPDATE_DISABLED"), "screenshots.gd doesn't draw the world through the waits")
	check(not shots.contains("vp.get_texture().get_image().save_png"), "and saves no single frame: every picture is `_shot`'s mean")
	check(shots.contains("frames.json"), "it writes down the frame each view was staged at")
	check(shots.contains("paused = true") and shots.contains("paused = false"), "the mean's frames are of a world standing still")
	check(shots.contains("people_bands = false"), "and its people tick as they do near you, not by how far the parked player is")
	var check_py := FileAccess.get_file_as_string(CHECK)
	check(check_py.contains('"--fixed-fps", "60"'), "golden_check.py starts Godot on the fixed step")
	check(check_py.contains("def off_pace("), "and fails a view staged late or rendered off the step")
	check(check_py.contains("timeout="), "a lot's render has a time limit")
	var ci := FileAccess.get_file_as_string("res://.github/workflows/visual.yml")
	check(ci.contains("--whole"), "the nightly's check wants every view rendered (a missing one fails)")
