extends RefCounted
## A cleaned clip baked for a body build (#1697; docs/MOCAP.md "Builds"; dials: config/body_builds.json
## `bake`): one recording, men who don't move alike. On the cleanup's own rig (tools/mocap/mocap_clean.gd,
## so what it measures is what the game plays), with r his mass over the average man's:
##   1. stance: each foot set out sideways by half his thighs' extra girth, standing and swinging
##      (the cleanup's own lock targets, moved; the legs reach them by its two-bone IK);
##   2. sway: the captured side sway made wider by his mass, and his hips carried toward the
##      standing foot by a share of the feet's move (an inverted pendulum's side sway follows its
##      step width), eased so it never jumps;
##   3. landing: at each heel strike his hips dip by land_m*(r-1) more and come back (a heavy man
##      lands harder; a light one springs);
##   4. timing: the frames with both feet down last 1 + ds_k*(r-1) as long (Spyropoulos, Pisciotta,
##      Pavlakis et al., "Biomechanical gait analysis in obese men", Arch. Phys. Med. Rehabil. 1991:
##      wider steps, longer double support), and his starts and stops r^(1/3) as long (the legs'
##      force goes as mass^(2/3), so what it gives him as mass^(-1/3)); the clip resampled, its marks
##      moved with it;
##   5. the cleanup run again on the result (jitter left alone): the feet relocked, the floor and his
##      balance checked; its report is the build's numbers.
## Written for this project; no code copied.

const MocapClean := preload("res://tools/mocap/mocap_clean.gd")
const BUILDS_PATH := "res://config/body_builds.json"

var cfg := {}
var mc  ## MocapClean


func _init(model := &"", over := {}) -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILDS_PATH))
	cfg = d if d is Dictionary else {}
	mc = MocapClean.new(over, model)


func builds() -> Array:
	return (cfg.get("builds", {}) as Dictionary).keys()


func average() -> String:
	return String(cfg.get("average", "average"))


func bake_dial(key: String) -> float:
	return float((cfg.get("bake", {}) as Dictionary).get(key, 0.0))


## His mass over the average man's.
func ratio(build: String) -> float:
	var bs: Dictionary = cfg.get("builds", {})
	var m: float = float((bs.get(build, {}) as Dictionary).get("mass_kg", 75.0))
	var a: float = float((bs.get(average(), {}) as Dictionary).get("mass_kg", 75.0))
	return m / maxf(a, 1.0)


## The cleaned clip `d` (its JSON) baked for `build`: {"clip": its JSON, "report": the cleanup's
## report on it (before = as cleaned, after = as baked), "gait": its gait numbers}. `opts` as
## MocapClean.clean's (a take's notes: "seated", "balance": false...).
func bake(d: Dictionary, build: String, opts := {}) -> Dictionary:
	var c: Dictionary = mc.read(d)
	var n: int = c.frames.size()
	if n < 4 or build == average():
		return {"clip": d, "report": {"skipped": "average" if build == average() else "too short"}, "gait": gait(c)}
	var r := ratio(build)
	var girth := float(((cfg.builds as Dictionary).get(build, {}) as Dictionary).get("thigh_girth_m", 0.0))
	var half := girth * 0.5 * bake_dial("stance_share")
	var ps: Array = mc.poses(c)
	var on: Dictionary = mc.contacts(c, ps)
	var sit: bool = opts.get("seated", mc.seated(c))
	var targets: Dictionary = mc.foot_targets(c, ps, on)
	var heads := _headings(c, ps)
	# 1. The feet set out: along his right (+x as he faces -z), the left foot the other way.
	for side: StringName in MocapClean.SIDES:
		var sign := 1.0 if side == &"r" else -1.0
		var tg: Array = targets[side][0]
		for i in n:
			var right := Vector3(cos(heads[i]), 0.0, -sin(heads[i]))
			tg[i] = (tg[i] as Vector3) + right * half * sign
	# 2. Sway: the captured side sway (his centre of mass about its path over a stride) made
	# 1 + sway_k*(r-1) as wide, and carried toward the standing foot by a share of the feet's move.
	var fps: float = c.fps
	if not sit:
		var gain := 1.0 + bake_dial("sway_k") * (r - 1.0)
		var xs := []
		var raw := []
		for i in n:
			var right := Vector3(cos(heads[i]), 0.0, -sin(heads[i]))
			xs.append(mc.com(ps[i]).dot(right))
			var l: bool = on.l[i]
			var rr: bool = on.r[i]
			raw.append(1.0 if rr and not l else (-1.0 if l and not rr else 0.0))
		var sm := _ease(xs, int(round(0.5 * fps)))
		var side := _ease(raw, int(round(bake_dial("sway_ease_s") * fps)))
		for i in n:
			var right := Vector3(cos(heads[i]), 0.0, -sin(heads[i]))
			var shift := (gain - 1.0) * (float(xs[i]) - float(sm[i])) / maxf(bake_dial("com_share"), 0.1) \
					+ half * bake_dial("sway_share") * float(side[i])
			c.root[i] = (c.root[i] as Vector3) + right * shift
	# 3. Landing: a dip at each heel strike after a real swing.
	var dips := []
	dips.resize(n)
	dips.fill(0.0)
	if not sit:
		var land := bake_dial("land_m") * (r - 1.0)
		var span := maxi(int(round(bake_dial("land_s") * fps)), 2)
		var min_swing := int(bake_dial("min_swing_frames"))
		for side: StringName in MocapClean.SIDES:
			var swing := 0
			for i in n:
				if on[side][i]:
					if swing >= min_swing:
						for k in span:
							if i + k < n:
								dips[i + k] = maxf(absf(dips[i + k]), absf(land * sin(PI * float(k) / float(span)))) * signf(land)
					swing = 0
				else:
					swing += 1
		for i in n:
			if c.hips[i] >= 0.0:
				c.hips[i] = float(c.hips[i]) - float(dips[i]) / mc.leg
	# The legs to their targets (a standing foot locked; the knee by the cleanup's rules).
	for i in n:
		var q: Dictionary = c.frames[i]
		for side: StringName in MocapClean.SIDES:
			var pose: Dictionary = mc.fk(q, c.root[i], c.hips[i])
			mc.reach(q, pose, side, targets[side][0][i], targets[side][1][i], on[side][i])
	# 4. Timing.
	var tau := _time_scale(c, on, r, sit)
	var out: Dictionary = mc.write(d, c)
	out = retime(out, tau)
	if opts.get("reclean", true) == false:
		return {"clip": out, "report": {}, "gait": gait(mc.read(out))}
	# 5. The cleanup again on it: feet relocked, floor and balance checked.
	var o2 := opts.duplicate()
	o2["jitter"] = false
	var res: Dictionary = mc.clean(out, o2)
	var baked: Dictionary = res.clip
	baked["build"] = build
	return {"clip": baked, "report": res.report, "gait": gait(mc.read(baked))}


## The way he faces each frame (rad, as MocapClean._heading), his pelvis's, smoothed over a stride.
func _headings(c: Dictionary, ps: Array) -> Array:
	var raw := []
	for p: Dictionary in ps:
		raw.append(MocapClean._heading(p.G[&"pelvis"]))
	# Unwrapped, then averaged over ~0.6 s.
	for i in range(1, raw.size()):
		raw[i] = float(raw[i - 1]) + angle_difference(float(raw[i - 1]), float(raw[i]))
	return _ease(raw, int(round(0.3 * float(c.fps))))


## A triangle-weighted moving average (half-width `e` frames).
static func _ease(xs: Array, e: int) -> Array:
	var n := xs.size()
	if e <= 0:
		return xs.duplicate()
	var out := []
	for k in n:
		var s := 0.0
		var ws := 0.0
		for m in range(-e, e + 1):
			var w := float(e + 1 - absi(m))
			s += float(xs[clampi(k + m, 0, n - 1)]) * w
			ws += w
		out.append(s / ws)
	return out


## How long each frame lasts for this build, over as captured.
func _time_scale(c: Dictionary, on: Dictionary, r: float, sit: bool) -> Array:
	var n: int = c.frames.size()
	var fps: float = c.fps
	var tau := []
	tau.resize(n)
	tau.fill(1.0)
	if sit:
		return tau
	var ds := 1.0 + bake_dial("ds_k") * (r - 1.0)
	# The root's speed over the ground, smoothed over the window: its change is his starts and stops.
	var sp := []
	for i in n:
		var a: Vector3 = c.root[maxi(i - 1, 0)]
		var b: Vector3 = c.root[mini(i + 1, n - 1)]
		sp.append(Vector2(b.x - a.x, b.z - a.z).length() * fps / float(maxi(mini(i + 1, n - 1) - maxi(i - 1, 0), 1)))
	var e := maxi(int(round(bake_dial("accel_window_s") * fps * 0.5)), 1)
	sp = _ease(sp, e)
	var floor_a := bake_dial("accel_floor")
	var acc_k := pow(r, 1.0 / 3.0)
	for i in n:
		var acc := absf(float(sp[mini(i + 1, n - 1)]) - float(sp[maxi(i - 1, 0)])) * fps * 0.5
		var w := smoothstep(floor_a * 0.5, floor_a, acc)
		var t := lerpf(1.0, acc_k, w)
		if on.l[i] and on.r[i]:
			t *= ds
		tau[i] = t
	return _ease(tau, 2)


## The clip `d` resampled at its own rate after each frame was made to last `tau[i]` times as long;
## its marks (events) moved with it.
static func retime(d: Dictionary, tau: Array) -> Dictionary:
	var fr: Array = d.get("frames", [])
	var n := fr.size()
	if n < 2:
		return d
	var fps := float(d.get("fps", 30.0))
	var times := PackedFloat32Array([0.0])
	for i in range(1, n):
		times.append(times[i - 1] + 0.5 * (float(tau[i - 1]) + float(tau[i])) / fps)
	var length := times[n - 1]
	var m := int(floor(length * fps + 1e-4)) + 1
	var out := d.duplicate(true)
	var frames := []
	var keys := {}
	for key in ["root", "yaw", "hip_height"]:
		if d.has(key) and (d[key] as Array).size() == n:
			keys[key] = []
	var j := 0
	for k in m:
		var t := float(k) / fps
		while j < n - 2 and times[j + 1] < t:
			j += 1
		var u := clampf((t - times[j]) / maxf(times[j + 1] - times[j], 1e-6), 0.0, 1.0)
		var a: Dictionary = fr[j]
		var b: Dictionary = fr[j + 1]
		var f := {}
		for s: String in a:
			var qa := Quaternion(a[s][0], a[s][1], a[s][2], a[s][3]).normalized()
			var bs: Array = b.get(s, a[s])
			var qb := Quaternion(bs[0], bs[1], bs[2], bs[3]).normalized()
			var q := qa.slerp(qb, u)
			f[s] = [snappedf(q.x, 1e-5), snappedf(q.y, 1e-5), snappedf(q.z, 1e-5), snappedf(q.w, 1e-5)]
		frames.append(f)
		for key: String in keys:
			var src: Array = d[key]
			if src[j] is Array:
				var pa := Vector3(src[j][0], src[j][1], src[j][2])
				var pb := Vector3(src[j + 1][0], src[j + 1][1], src[j + 1][2])
				var p := pa.lerp(pb, u)
				keys[key].append([snappedf(p.x, 1e-4), snappedf(p.y, 1e-4), snappedf(p.z, 1e-4)])
			else:
				keys[key].append(snappedf(lerpf(float(src[j]), float(src[j + 1]), u), 1e-4))
	out["frames"] = frames
	for key: String in keys:
		out[key] = keys[key]
	var ev: Dictionary = d.get("events", {})
	var ev2 := {}
	for name: String in ev:
		var x := clampf(float(ev[name]) * fps, 0.0, float(n - 1))
		var i0 := mini(int(floor(x)), n - 2)
		ev2[name] = snappedf(lerpf(times[i0], times[i0 + 1], x - float(i0)), 0.001)
	out["events"] = ev2
	if out.has("length_s"):
		out["length_s"] = snappedf(float(m - 1) / fps, 0.01)
	return out


## A clip's gait numbers (the bake's measure; the test's): its stance width (the feet's mean
## distance apart sideways while both are down, m), its double support (the share of the frames
## with a foot down that have both), its step length (the standing feet's mean distance apart along
## his way when the next goes down, ankle to ankle, m) and his side sway (his centre of mass's mean shift toward
## the standing foot while he's on one, m).
func gait(c: Dictionary) -> Dictionary:
	var ps: Array = mc.poses(c)
	var on: Dictionary = mc.contacts(c, ps)
	var n := ps.size()
	var heads := _headings(c, ps)
	var width := 0.0
	var wn := 0
	var both := 0
	var any := 0
	var steps := 0.0
	var sn := 0
	for i in n:
		var l: bool = on.l[i]
		var r: bool = on.r[i]
		if l or r:
			any += 1
		var right := Vector3(cos(heads[i]), 0.0, -sin(heads[i]))
		var fwd := Vector3(-sin(heads[i]), 0.0, -cos(heads[i]))
		var pl: Vector3 = mc.low_point(ps[i], &"l")[1]
		var pr: Vector3 = mc.low_point(ps[i], &"r")[1]
		if l and r:
			both += 1
			width += absf((pr - pl).dot(right))
			wn += 1
		for side: StringName in MocapClean.SIDES:
			if i > 0 and on[side][i] and not on[side][i - 1]:
				var other: StringName = &"l" if side == &"r" else &"r"
				if on[other][i]:  # ankle to ankle (#1728: the low points are a heel and a toe by then)
					var al: Vector3 = ps[i].P[&"foot_l"]
					var ar: Vector3 = ps[i].P[&"foot_r"]
					steps += absf((ar - al).dot(fwd))
					sn += 1
	# Sway: his centre of mass's shift toward the standing foot, over the frames on one foot, about
	# its path smoothed over a stride.
	var xs := []
	for i in n:
		var right := Vector3(cos(heads[i]), 0.0, -sin(heads[i]))
		xs.append(mc.com(ps[i]).dot(right))
	var sm := _ease(xs, int(round(0.5 * float(c.fps))))
	var sway := 0.0
	var single := 0
	for i in n:
		var l: bool = on.l[i]
		var r: bool = on.r[i]
		if l != r:
			sway += (float(xs[i]) - float(sm[i])) * (1.0 if r else -1.0)
			single += 1
	sway /= maxf(single, 1)
	return {"stance_width_m": snappedf(width / maxf(wn, 1), 0.001), "double_support": snappedf(float(both) / maxf(any, 1), 0.001),
		"step_m": snappedf(steps / maxf(sn, 1), 0.001), "sway_m": snappedf(sway, 0.001), "frames": n,
		"length_s": snappedf(float(n - 1) / float(c.fps), 0.01)}
