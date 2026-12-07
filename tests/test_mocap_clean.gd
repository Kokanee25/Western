extends TestCase
## The mocap cleanup (#1413, tools/mocap/mocap_clean.gd): a seeded clip of a man standing whose feet
## slide and sink and whose every joint shakes, with one fast arm swing (a draw's snap), comes out
## with his feet held and on the floor, the shake gone and the swing as fast; a flight too flat for
## a body in the air is mended into a step; a real hop is kept; a seated man isn't balanced.

const MocapClean := preload("res://tools/mocap/mocap_clean.gd")
const FPS := 30.0


## A man at rest for `n` frames, his hips at `hips` leg lengths (-1: at rest).
func _clip(mc: RefCounted, n: int) -> Dictionary:
	var rest_hips: float = (mc.hip_rest - mc.ankle_rest) / mc.leg
	var frames := []
	var root := []
	var hh := []
	for i in n:
		var f := {}
		for sid: StringName in mc.order:
			f[String(sid)] = [0.0, 0.0, 0.0, 1.0]
		frames.append(f)
		root.append([0.0, 0.0, 0.0])
		hh.append(rest_hips)
	return {"name": "test", "fps": FPS, "frames": frames, "root": root, "hip_height": hh, "events": {}, "strikes": []}


static func _put(d: Dictionary, i: int, sid: String, q: Quaternion) -> void:
	d.frames[i][sid] = [q.x, q.y, q.z, q.w]


static func _q(d: Dictionary, i: int, sid: String) -> Quaternion:
	var a: Array = d.frames[i][sid]
	return Quaternion(a[0], a[1], a[2], a[3])


## Sliding 0.3 m, sunk 3 cm, shaking (seeded), the right arm swung 100 degrees in 4 frames.
func _bad_clip(mc: RefCounted) -> Dictionary:
	var n := 90
	var d := _clip(mc, n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1413
	var sink: float = 0.03 / mc.leg
	for i in n:
		d.root[i] = [0.3 * float(i) / float(n - 1) + rng.randf_range(-0.004, 0.004), 0.0, rng.randf_range(-0.004, 0.004)]
		d.hip_height[i] = float(d.hip_height[i]) - sink
		var swing := clampf(float(i - 40) / 4.0, 0.0, 1.0)
		_put(d, i, "upper_arm_r", Quaternion(Vector3.RIGHT, deg_to_rad(-100.0) * swing))
		for sid: StringName in mc.order:
			var jit := Quaternion(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized(),
					deg_to_rad(rng.randf_range(-1.5, 1.5)))
			_put(d, i, String(sid), jit * _q(d, i, String(sid)))
	return d


func test_feet_locked_jitter_off_snap_kept() -> void:
	var mc = MocapClean.new()
	var res: Dictionary = mc.clean(_bad_clip(mc))
	var b: Dictionary = res.report.before
	var a: Dictionary = res.report.after
	check(b.slide_m > 0.4, "the seeded clip slides (both feet, %.3f m)" % b.slide_m)
	check(b.under_floor_m > 0.02, "and sinks (%.3f m)" % b.under_floor_m)
	check(a.slide_m < 0.01, "cleaned, the standing feet hold (%.3f m of slide)" % a.slide_m)
	check(a.under_floor_m < 0.003, "and no sole is under the floor (%.3f m)" % a.under_floor_m)
	check(a.jitter < b.jitter * 0.45, "the shake is mostly gone (jitter %.0f -> %.0f)" % [b.jitter, a.jitter])
	check(a.snap_rad_s > b.snap_rad_s * 0.8 and a.snap_rad_s > 8.0,
			"the fast swing keeps its snap (%.1f -> %.1f rad/s)" % [b.snap_rad_s, a.snap_rad_s])
	# The arm ends where it was swung to.
	var c: Dictionary = mc.read(res.clip)
	var end: Quaternion = c.frames[60][&"upper_arm_r"]
	var want := Quaternion(Vector3.RIGHT, deg_to_rad(-100.0))
	check(rad_to_deg(end.angle_to(want)) < 4.0, "the swung arm arrives (%.1f degrees off)" % rad_to_deg(end.angle_to(want)))
	check(res.report.done.ik_missed_m < 0.005, "the legs reach their marks (%.3f m short)" % res.report.done.ik_missed_m)


## Both feet up for a few frames while his hips don't rise: no body leaves the ground like that.
func test_weightless_step_mended() -> void:
	var mc = MocapClean.new()
	var d := _clip(mc, 40)
	for i in range(18, 23):
		for s in ["l", "r"]:
			_put(d, i, "shin_" + s, Quaternion(Vector3.RIGHT, deg_to_rad(70.0)))
	var res: Dictionary = mc.clean(d, {"jitter": false})
	check_eq(res.report.done.flights_mended, 1, "the flat flight is mended into a step")
	check(res.report.after.under_floor_m < 0.003, "no foot under the floor")


## A hop whose hips rise as a body thrown up does: kept in the air.
func test_real_hop_kept() -> void:
	var mc = MocapClean.new()
	var d := _clip(mc, 50)
	var t_air := 0.4
	var g := 9.81
	for i in range(18, 18 + int(t_air * FPS) + 1):
		var t := float(i - 18) / FPS
		var rise := 0.5 * g * t * (t_air - t)
		d.hip_height[i] = float(d.hip_height[i]) + rise / mc.leg
	var res: Dictionary = mc.clean(d, {"jitter": false})
	check_eq(res.report.done.flights_mended, 0, "a real hop stays a flight")


func test_seated_not_balanced() -> void:
	var mc = MocapClean.new()
	var d := _clip(mc, 30)
	for i in 30:
		d.hip_height[i] = 0.5
		_put(d, i, "thigh_l", Quaternion(Vector3.RIGHT, deg_to_rad(90.0)))
		_put(d, i, "thigh_r", Quaternion(Vector3.RIGHT, deg_to_rad(90.0)))
		_put(d, i, "shin_l", Quaternion(Vector3.RIGHT, deg_to_rad(-90.0)))
		_put(d, i, "shin_r", Quaternion(Vector3.RIGHT, deg_to_rad(-90.0)))
	var res: Dictionary = mc.clean(d)
	check(res.report.done.seated, "hips at half a leg: seated")
	check_eq(res.report.done.balance_frames_moved, 0, "seated, nothing is moved for balance")


## The four mission clips' stand-ins (tests/mocap/, as retargeted): cleaned, the standing feet hold
## and stay on the floor, and the fast moves keep their speed (the knock's blow, the kick's boot).
func test_real_takes() -> void:
	var notes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/mocap/notes.json"))
	var fast := {"knock_door": &"forearm_r", "kick_chair": &"shin_r", "carry_shoulder": &"", "deal_cards": &""}
	for nm: String in fast:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/mocap/%s.json" % nm))
		var mc = MocapClean.new()
		var res: Dictionary = mc.clean(d, notes.get(nm, {}))
		var a: Dictionary = res.report.after
		check(a.slide_m < 0.01, "%s: the standing feet hold (%.3f m of slide, %.3f before)" % [nm, a.slide_m, res.report.before.slide_m])
		check(a.under_floor_m < 0.003, "%s: no sole under the floor (%.3f m)" % [nm, a.under_floor_m])
		if fast[nm] != &"":
			var before := _peak(mc.read(d), fast[nm])
			var after := _peak(mc.read(res.clip), fast[nm])
			check(after > before * 0.9, "%s: the %s keeps its speed (%.1f -> %.1f rad/s)" % [nm, fast[nm], before, after])


## A joint's fastest turn over the clip (rad/s), from the third-fastest frame (a one-frame flip in
## the capture isn't a move).
static func _peak(c: Dictionary, sid: StringName) -> float:
	var v := []
	for i in range(1, c.frames.size()):
		v.append((c.frames[i - 1][sid] as Quaternion).angle_to(c.frames[i][sid]) * float(c.fps))
	v.sort()
	return v[maxi(v.size() - 3, 0)]
