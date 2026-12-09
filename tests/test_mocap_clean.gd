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


## A take sunk into the floor as a whole (#1683: the carry's soles 3-5 cm under, so the lock bent
## its knees to lift them): moved up by its sink first, the straight knees kept straight.
func test_sunk_take_raised_not_folded() -> void:
	var mc = MocapClean.new()
	var d := _clip(mc, 40)
	for i in 40:
		d.hip_height[i] = float(d.hip_height[i]) - 0.04 / mc.leg
	var res: Dictionary = mc.clean(d, {"jitter": false})
	check_near(res.report.done.floor_raised_m, 0.04, 0.01, "raised by its sink")
	check(res.report.done.knee_extra_bend_deg < 12.0, "the knees not folded to lift the soles (%.1f deg)" % res.report.done.knee_extra_bend_deg)
	check(res.report.after.under_floor_m < 0.003, "no foot under the floor")


## The fault Sean saw (#1683): a straight captured leg whose foot the lock moves a little (up and
## back) was read as bent backward and the knee folded back and in. The knee goes forward, over the
## foot, and bends no more than the cap past the capture; what's short, the foot gives.
func test_knee_forward_and_capped() -> void:
	var mc = MocapClean.new()
	var d := _clip(mc, 30)
	var c: Dictionary = mc.read(d)
	for lift in [0.02, 0.06, 0.15]:
		var q: Dictionary = (c.frames[0] as Dictionary).duplicate()
		var pose: Dictionary = mc.fk(q, c.root[0], c.hips[0])
		var A: Vector3 = pose.P[&"foot_l"]
		var fwd: Vector3 = mc.foot_forward(pose.G[&"foot_l"], &"foot_l")
		var r: Array = mc.reach(q, pose, &"l", A + Vector3(0.0, lift, 0.0) - fwd * 0.05)
		var p2: Dictionary = mc.fk(q, c.root[0], c.hips[0])
		var H: Vector3 = p2.P[&"thigh_l"]
		var K: Vector3 = p2.P[&"shin_l"]
		var A2: Vector3 = p2.P[&"foot_l"]
		check(MocapClean._knee_way(H, K, A2).dot(fwd) > 0.5, "lifted %.2f m: the knee forward over the foot" % lift)
		check(float(r[2]) <= mc.dial("knee", "max_extra_bend_cap_deg") + 0.5, "lifted %.2f m: bent at most the cap past the capture (%.1f deg)" % [lift, r[2]])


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
		# The feet hold, except where holding one would fold the knee (#1683): then a little slide.
		var let: float = res.report.done.knee_let_slide_m
		check(a.slide_m < 0.01 or (let > 0.0 and a.slide_m < 0.4 * float(res.report.before.slide_m)),
			"%s: the standing feet hold (%.3f m of slide, %.3f before)" % [nm, a.slide_m, res.report.before.slide_m])
		check(float(res.report.done.knee_extra_bend_deg) <= mc.dial("knee", "max_extra_bend_cap_deg") + 0.5,
			"%s: no knee bent more than the cap past its capture (%.1f deg)" % [nm, res.report.done.knee_extra_bend_deg])
		check(float(res.report.done.knee_turned_deg) <= 15.0, "%s: the standing knees keep the capture's way (%.1f deg)" % [nm, res.report.done.knee_turned_deg])
		# The carry's capture sinks its left toe 2 cm into the floor in its last 8 frames as he sets the
		# load down; with his sole flat (#1728) the knee cap (#1683) leaves 5 mm of it on 3 frames.
		var sink := 0.006 if nm == "carry_shoulder" else 0.003
		check(a.under_floor_m < sink, "%s: no sole under the floor (%.3f m)" % [nm, a.under_floor_m])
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


## The game plays a cleaned take with the feet where the cleanup put them (#1704): every travel
## walked however slow (the knock's sway, under the half millimetre a tick walking's _slide skips),
## from its first tick (not lost to the ease in: the carry's 5 cm), and the hips at the clip's
## height, not trailing it. Each frame's heel and toe within 3 mm of the clean pass's own posing.
func test_game_feet_where_the_cleanup_put_them() -> void:
	var notes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/mocap/notes.json"))
	var world := Node3D.new()
	add_child(world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	var m := HumanBody.new()
	m.person_id = &"mocap_feet"
	m.rng_seed = 7
	m.has_gun = false
	m.walk_clip = &"none"
	world.add_child(m)
	m.global_rotation.y = 2.0
	await physics_frames(20)
	var mc = MocapClean.new({}, m.body_model)
	for nm: String in ["knock_door", "carry_shoulder"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/mocap/%s.json" % nm))
		var clean: Dictionary = mc.clean(d, notes.get(nm, {})).clip
		var id := StringName("test_mocap_feet/" + nm)
		var c := MotionClip.new()
		c._read(id, clean)
		MotionClip._cache[id] = c
		var cc: Dictionary = mc.read(clean)
		var r0 := Vector3((cc.root[0] as Vector3).x, 0.0, (cc.root[0] as Vector3).z)
		for i in cc.root.size():
			cc.root[i] = (cc.root[i] as Vector3) - r0
		var inv := m.global_transform.affine_inverse()
		m.play_clip(id)
		var off := 0.0
		var seen := 0
		while m.clip_playing():
			await physics_frames(1)
			var at := m.clip_time() * 30.0
			if not m.clip_playing() or m._clip_w < 0.999 or absf(at - roundf(at)) > 0.01:
				continue
			var p: Dictionary = mc.fk(cc.frames[int(roundf(at))], cc.root[int(roundf(at))], cc.hips[int(roundf(at))])
			for side: StringName in [&"l", &"r"]:
				var sid := StringName("foot_" + side)
				var s: Dictionary = m.anatomy.segments[sid]
				var pv := m.pivots[sid] as Node3D
				var want: Array = mc.foot_points(p, side)
				for j in 2:
					var e: Vector3 = inv * (pv.global_transform * (((s.a if j == 0 else s.b) as Vector3) - m._pivot_rest(sid)))
					off = maxf(off, e.distance_to(want[j]))
			seen += 1
		check(seen > 100, "%s: played through (%d frames measured)" % [nm, seen])
		check(off < 0.003, "%s: the game's heels and toes where the cleanup put them (%.4f m off at most)" % [nm, off])
		MotionClip._cache.erase(id)
		m.global_position = Vector3.ZERO
		await physics_frames(15)
	# A clip that creeps slower than walking would cast (2.4 cm/s, 0.4 mm a tick) toward a wall
	# stops at it, as a walk would, not through it.
	m.stop_clip()
	m.global_rotation.y = 0.0
	m.global_position = Vector3.ZERO
	await physics_frames(15)
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var ws := CollisionShape3D.new()
	var wb := BoxShape3D.new()
	wb.size = Vector3(4, 3, 0.2)
	ws.shape = wb
	wall.add_child(ws)
	wall.position = Vector3(0, 1.5, -0.6)
	world.add_child(wall)
	var slow: Dictionary = _clip(mc, 601)
	for i in 601:
		slow.root[i] = [0.0, 0.0, -0.024 * float(i) / FPS]
	var sc := MotionClip.new()
	sc._read(&"test_mocap_feet/creep", slow)
	MotionClip._cache[&"test_mocap_feet/creep"] = sc
	m.play_clip(&"test_mocap_feet/creep")
	while m.clip_playing():
		await physics_frames(1)
	MotionClip._cache.erase(&"test_mocap_feet/creep")
	# The wall's near face is 0.5 m ahead; his walking sphere (0.26 m) stops 0.24 m on.
	check(m.global_position.z > -0.26 and m.global_position.z < -0.2, "a slow clip stops at a wall (%.3f m on, 0.24 m to it, 0.48 m asked)" % -m.global_position.z)
	world.queue_free()
	await physics_frames(1)


## A kick kept low (Sean, #1739: "a swipe or low kick to the chair legs", not a ninja kick): the card
## cheat's kick_back as the game has it never lifts a boot over a chair's seat (0.47 m: its legs are
## under it), and low_kick lowers a high kick to its top with the standing leg and the root untouched.
func test_a_kick_kept_low() -> void:
	var mc := MocapClean.new({}, &"")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/animations/kick_back.json"))
	var c: Dictionary = mc.read(d)
	var high := 0.0
	for p: Dictionary in mc.poses(c):
		for s: StringName in [&"l", &"r"]:
			for e: Vector3 in mc.foot_points(p, s):
				high = maxf(high, e.y)
	check(high < 0.47, "the kick's boot stays under a chair's seat (%.2f m)" % high)
	check(float(d.events.kick_height_m) < 0.3, "it strikes low (the ankle %.2f m up)" % float(d.events.kick_height_m))
	# A high kick made of the same: the right leg swung up behind him, knee folded, over 20 frames.
	var k := _clip(mc, 20)
	for i in 20:
		var a := sin(PI * i / 19.0)
		_put(k, i, "thigh_r", Quaternion(Vector3.RIGHT, deg_to_rad(-70.0 * a)))
		_put(k, i, "shin_r", Quaternion(Vector3.RIGHT, deg_to_rad(-80.0 * a)))
	var kc: Dictionary = mc.read(k)
	var left_before: Array = kc.frames.map(func(q: Dictionary) -> Quaternion: return q[&"thigh_l"])
	var rep: Dictionary = mc.low_kick(kc, &"r", 0.25)
	check(float(rep.peak_m) > 0.5, "the test kick is high (%s)" % [rep])
	check(float(rep.top_m) <= 0.26 and int(rep.frames) > 0, "lowered to its top (%s)" % [rep])
	for i in 20:
		check((kc.frames[i][&"thigh_l"] as Quaternion).is_equal_approx(left_before[i]), "the standing leg untouched (%d)" % i)
