extends RefCounted
## The mocap cleanup (#1413, docs/MOCAP.md "Cleaning takes"): a retargeted clip (the JSON MotionClip
## plays, as tools/blender/retarget_motion.py writes it) made fit to play, on the game's own rig
## (Anatomy, the pivots HumanBody turns its segments about, the hips' height as HumanBody drops his
## rig by it):
##   1. jitter off: each joint and the root through a One Euro filter (Casiez, Roussel and Vogel,
##      "1 Euro Filter", CHI 2012), run forward and backward and averaged so nothing lags; its
##      cutoff rises with speed, so a still hand is smoothed hard and a fast one (a draw) keeps
##      its snap;
##   2. the feet's contacts found (sole near the floor and slow, with hysteresis);
##   3. a physics filter: a flight shorter than its ballistic arc allows is a missed step (the
##      lower foot stays down: no weightless steps); a stood man whose extrapolated centre of mass
##      (Hof, Gazendam and Sinke, J. Biomech. 2005) stays outside his feet longer than a stumble
##      is moved back over them, by his hips, the feet held where they were (in the spirit of
##      Yamane and Nakamura's "Dynamics Filter", IEEE T-RA 2003: the captured motion is the
##      reference, the body's balance decides what of it can be kept); segment masses by de Leva,
##      J. Biomech. 1996;
##   4. the feet locked: the root's drift under a standing foot taken out, then each standing
##      foot's lowest point held where it was put down and its sole on the floor by two-bone IK on
##      the thigh and shin, the hips lowered where the leg can't reach (after Kovar, Schreiner and
##      Gleicher, "Footskate cleanup for motion capture editing", SCA 2002); no sole under the
##      floor while it swings.
## Written for this project; no code copied. Dials: config/mocap_clean.json. Run on a folder by
## tools/mocap/clean_clips.gd (tools/mocap/clean_takes.sh does the retarget and this in one go).

const DIALS_PATH := "res://config/mocap_clean.json"
## Segment masses as shares of the body (de Leva 1996, male; the trunk split into our three).
const MASS := {&"head": 0.069, &"neck": 0.012, &"chest": 0.159, &"abdomen": 0.163, &"pelvis": 0.112,
	&"upper_arm_l": 0.027, &"upper_arm_r": 0.027, &"forearm_l": 0.016, &"forearm_r": 0.016,
	&"hand_l": 0.006, &"hand_r": 0.006, &"thigh_l": 0.142, &"thigh_r": 0.142,
	&"shin_l": 0.043, &"shin_r": 0.043, &"foot_l": 0.014, &"foot_r": 0.014}
const SIDES := [&"l", &"r"]

var dials := {}
var anatomy: Anatomy
var order: Array[StringName] = []
var pivot := {}  ## segment -> its joint at rest (as HumanBody._pivot_rest)
var center := {}  ## segment -> its middle at rest
var leg := 0.9  ## thigh + shin (as HumanBody._leg_length)
var hip_rest := 0.0
var ankle_rest := 0.0
var sole_r := 0.05  ## the foot capsule's radius: the sole is this under its line
var _thigh_len := {}
var _shin_len := {}


## `model`: the man the clip is cleaned for (his anatomy fitted to his own proportions, as HumanBody
## plays him: Anatomy.for_model); empty, the shared one. The game's people are the MetaHuman townsman in
## debug and local builds (config/private_cast.json), so clean_takes.sh cleans for him when he's laid in.
func _init(over := {}, model := &"") -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIALS_PATH))
	dials = d if d is Dictionary else {}
	_merge(dials, over)
	anatomy = Anatomy.for_model(model)
	order = anatomy.segment_order()
	for sid: StringName in order:
		var s: Dictionary = anatomy.segments[sid]
		center[sid] = ((s.a as Vector3) + (s.b as Vector3)) * 0.5
		if s.parent == &"":
			pivot[sid] = center[sid]
		elif String(sid).begins_with("foot"):
			pivot[sid] = anatomy.segments[s.parent].b
		else:
			pivot[sid] = s.a
	var t: Dictionary = anatomy.segments[&"thigh_l"]
	var sh: Dictionary = anatomy.segments[&"shin_l"]
	leg = ((t.b as Vector3) - (t.a as Vector3)).length() + ((sh.b as Vector3) - (sh.a as Vector3)).length()
	hip_rest = (pivot[&"thigh_l"] as Vector3).y
	ankle_rest = (pivot[&"foot_l"] as Vector3).y
	sole_r = float(anatomy.segments[&"foot_l"].radius)
	for s: StringName in SIDES:
		_thigh_len[s] = ((pivot[StringName("shin_" + s)] as Vector3) - (pivot[StringName("thigh_" + s)] as Vector3)).length()
		_shin_len[s] = ((pivot[StringName("foot_" + s)] as Vector3) - (pivot[StringName("shin_" + s)] as Vector3)).length()


static func _merge(into: Dictionary, over: Dictionary) -> void:
	for k: Variant in over:
		if into.get(k) is Dictionary and over[k] is Dictionary:
			_merge(into[k], over[k])
		else:
			into[k] = over[k]


func dial(group: String, key: String) -> float:
	return float((dials.get(group, {}) as Dictionary).get(key, 0.0))


# --- The clip in and out ---------------------------------------------------------------------------

## A clip's JSON (as MotionClip reads it) as arrays to work on.
func read(d: Dictionary) -> Dictionary:
	var c := {"fps": float(d.get("fps", 30.0)), "frames": [], "root": [], "hips": []}
	for fr: Dictionary in d.get("frames", []):
		var q := {}
		for k: String in fr:
			var a: Array = fr[k]
			q[StringName(k)] = Quaternion(a[0], a[1], a[2], a[3]).normalized()
		c.frames.append(q)
	var n: int = c.frames.size()
	var r: Array = d.get("root", [])
	var h: Array = d.get("hip_height", [])
	for i in n:
		var p: Array = r[mini(i, r.size() - 1)] if not r.is_empty() else [0.0, 0.0, 0.0]
		c.root.append(Vector3(p[0], p[1], p[2]))
		c.hips.append(float(h[mini(i, h.size() - 1)]) if not h.is_empty() else -1.0)
	return c


## The worked arrays back into the clip's JSON (every other field kept).
func write(d: Dictionary, c: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	var frames := []
	for q: Dictionary in c.frames:
		var f := {}
		for k: StringName in q:
			var v: Quaternion = q[k]
			f[String(k)] = [snappedf(v.x, 1e-5), snappedf(v.y, 1e-5), snappedf(v.z, 1e-5), snappedf(v.w, 1e-5)]
		frames.append(f)
	out["frames"] = frames
	var root := []
	for p: Vector3 in c.root:
		root.append([snappedf(p.x, 1e-4), snappedf(p.y, 1e-4), snappedf(p.z, 1e-4)])
	out["root"] = root
	if d.has("hip_height"):
		var hh := []
		for h: float in c.hips:
			hh.append(snappedf(h, 1e-4))
		out["hip_height"] = hh
	return out


# --- The body --------------------------------------------------------------------------------------

## Where his rig sits up from rest for hips `h` (leg lengths; HumanBody drops his rig the same way).
func drop_of(h: float) -> float:
	return h * leg + ankle_rest - hip_rest if h >= 0.0 else 0.0


## Each segment's turn from rest (G) and its joint (P) in his frame, the floor at y = 0.
func fk(q: Dictionary, root: Vector3, h: float) -> Dictionary:
	var G := {}
	var P := {}
	for sid: StringName in order:
		var par: StringName = anatomy.segments[sid].parent
		var l: Quaternion = q.get(sid, Quaternion.IDENTITY)
		if par == &"":
			G[sid] = l
			P[sid] = (pivot[sid] as Vector3) + Vector3(root.x, drop_of(h), root.z)
		else:
			G[sid] = (G[par] as Quaternion) * l
			P[sid] = (P[par] as Vector3) + (G[par] as Quaternion) * ((pivot[sid] as Vector3) - (pivot[par] as Vector3))
	return {"G": G, "P": P}


## A rest-space point of a segment, posed.
func point(pose: Dictionary, sid: StringName, rest_p: Vector3) -> Vector3:
	return (pose.P[sid] as Vector3) + (pose.G[sid] as Quaternion) * (rest_p - (pivot[sid] as Vector3))


## The foot's heel and toe (its capsule's ends), posed.
func foot_points(pose: Dictionary, side: StringName) -> Array:
	var sid := StringName("foot_" + side)
	var s: Dictionary = anatomy.segments[sid]
	return [point(pose, sid, s.a), point(pose, sid, s.b)]


## The sole's lowest point: [index (0 heel, 1 toe), the point, the sole's height over the floor].
func low_point(pose: Dictionary, side: StringName) -> Array:
	var pts := foot_points(pose, side)
	var i := 0 if (pts[0] as Vector3).y <= (pts[1] as Vector3).y else 1
	return [i, pts[i], (pts[i] as Vector3).y - sole_r]


func com(pose: Dictionary) -> Vector3:
	var s := Vector3.ZERO
	var m := 0.0
	for sid: StringName in MASS:
		if pose.P.has(sid):
			s += point(pose, sid, center[sid]) * float(MASS[sid])
			m += float(MASS[sid])
	return s / maxf(m, 1e-6)


func poses(c: Dictionary, root_key := "root") -> Array:
	var out := []
	for i in c.frames.size():
		out.append(fk(c.frames[i], c[root_key][i], c.hips[i]))
	return out


# --- 1. Jitter -------------------------------------------------------------------------------------

static func _alpha(cut: float, dt: float) -> float:
	var tau := 1.0 / (TAU * cut)
	return 1.0 / (1.0 + tau / dt)


## One pass of the One Euro filter over rows of numbers (frames x dims).
static func _euro_pass(xs: Array, fps: float, min_cut: float, beta: float, d_cut: float) -> Array:
	var dt := 1.0 / fps
	var out := []
	var prev: PackedFloat32Array
	var dprev: PackedFloat32Array
	for i in xs.size():
		var x: PackedFloat32Array = xs[i]
		if i == 0:
			prev = x.duplicate()
			dprev = PackedFloat32Array()
			dprev.resize(x.size())
			out.append(prev.duplicate())
			continue
		var ad := _alpha(d_cut, dt)
		var speed := 0.0
		for k in x.size():
			var dx := (x[k] - prev[k]) / dt
			dprev[k] = dprev[k] + ad * (dx - dprev[k])
			speed += dprev[k] * dprev[k]
		var a := _alpha(min_cut + beta * sqrt(speed), dt)
		for k in x.size():
			prev[k] = prev[k] + a * (x[k] - prev[k])
		out.append(prev.duplicate())
	return out


## Forward and backward, averaged: no lag either way.
static func euro(xs: Array, fps: float, min_cut: float, beta: float, d_cut: float) -> Array:
	if xs.size() < 3:
		return xs
	var f := _euro_pass(xs, fps, min_cut, beta, d_cut)
	var rev := xs.duplicate()
	rev.reverse()
	var b := _euro_pass(rev, fps, min_cut, beta, d_cut)
	b.reverse()
	var out := []
	for i in xs.size():
		var row := PackedFloat32Array()
		row.resize((xs[i] as PackedFloat32Array).size())
		for k in row.size():
			row[k] = ((f[i] as PackedFloat32Array)[k] + (b[i] as PackedFloat32Array)[k]) * 0.5
		out.append(row)
	return out


func smooth(c: Dictionary) -> void:
	var fps: float = c.fps
	var mc := dial("jitter", "joint_min_cutoff_hz")
	var be := dial("jitter", "joint_beta")
	var dc := dial("jitter", "d_cutoff_hz")
	var keys := {}
	for q: Dictionary in c.frames:
		for k: StringName in q:
			keys[k] = true
	for k: StringName in keys:
		var rows := []
		var last := Quaternion.IDENTITY
		for q: Dictionary in c.frames:
			var v: Quaternion = q.get(k, last)
			if v.dot(last) < 0.0:  # one hemisphere, so the numbers run on
				v = -v
			last = v
			rows.append(PackedFloat32Array([v.x, v.y, v.z, v.w]))
		var f := euro(rows, fps, mc, be, dc)
		for i in c.frames.size():
			if (c.frames[i] as Dictionary).has(k):
				var r: PackedFloat32Array = f[i]
				c.frames[i][k] = Quaternion(r[0], r[1], r[2], r[3]).normalized()
	var rr := []
	for i in c.root.size():
		var p: Vector3 = c.root[i]
		rr.append(PackedFloat32Array([p.x, p.y, p.z, c.hips[i]]))
	var rf := euro(rr, fps, dial("jitter", "root_min_cutoff_hz"), dial("jitter", "root_beta"), dc)
	for i in c.root.size():
		var r: PackedFloat32Array = rf[i]
		c.root[i] = Vector3(r[0], r[1], r[2])
		if c.hips[i] >= 0.0:
			c.hips[i] = r[3]


# --- 2. Contacts -----------------------------------------------------------------------------------

## Each foot's standing frames: side -> Array[bool].
func contacts(c: Dictionary, ps: Array) -> Dictionary:
	var n := ps.size()
	var fps: float = c.fps
	var out := {}
	for side: StringName in SIDES:
		var on := []
		var standing := false
		for i in n:
			var lp := low_point(ps[i], side)
			# The speed of the end that's lowest now, on the frames either side (#1728: with the sole
			# flat, heel and toe trade being lowest as it rolls; the two ends' 20 cm apart isn't speed).
			var a: Vector3 = foot_points(ps[maxi(i - 1, 0)], side)[lp[0]]
			var b: Vector3 = foot_points(ps[mini(i + 1, n - 1)], side)[lp[0]]
			var span := float(mini(i + 1, n - 1) - maxi(i - 1, 0))
			var v := Vector2(b.x - a.x, b.z - a.z).length() * fps / maxf(span, 1.0)
			var h: float = lp[2]
			if standing:
				standing = h < dial("contact", "off_height") and v < dial("contact", "off_speed")
			else:
				standing = h < dial("contact", "on_height") and v < dial("contact", "on_speed")
			on.append(standing)
		_fill(on, int(dial("contact", "fill_frames")), true)
		_fill(on, int(dial("contact", "min_frames")) - 1, false)
		out[side] = on
	return out


## Runs of `not value` no longer than `n` (and not at the ends) set to `value`.
static func _fill(a: Array, n: int, value: bool) -> void:
	if n <= 0:
		return
	var i := 0
	while i < a.size():
		if a[i] != value:
			var j := i
			while j < a.size() and a[j] != value:
				j += 1
			if i > 0 and j < a.size() and j - i <= n:
				for k in range(i, j):
					a[k] = value
			i = j
		else:
			i += 1


# --- 3. The physics filter -------------------------------------------------------------------------

## Flights too short and too flat for a body in the air: the lower foot stays down. Returns how
## many were mended.
func mend_flights(c: Dictionary, ps: Array, on: Dictionary) -> int:
	var n := ps.size()
	var fps: float = c.fps
	var g := dial("physics", "gravity")
	var mended := 0
	var i := 0
	while i < n:
		if on.l[i] or on.r[i]:
			i += 1
			continue
		var j := i
		while j < n and not on.l[j] and not on.r[j]:
			j += 1
		if i > 0 and j < n and float(j - i) / fps <= dial("physics", "max_flight_fix_s"):
			var t := float(j - i + 1) / fps
			var edge := (com(ps[i - 1]).y + com(ps[j]).y) * 0.5
			var peak := -INF
			for k in range(i, j):
				peak = maxf(peak, com(ps[k]).y)
			if peak - edge < dial("physics", "flight_rise_share") * g * t * t / 8.0:
				for k in range(i, j):
					var side: StringName = &"l" if low_point(ps[k], &"l")[2] <= low_point(ps[k], &"r")[2] else &"r"
					on[side][k] = true
				mended += 1
		i = j
	return mended


func seated(c: Dictionary) -> bool:
	var hs: Array = c.hips.filter(func(h: float) -> bool: return h >= 0.0)
	if hs.is_empty():
		return false
	hs.sort()
	return float(hs[hs.size() / 2]) < dial("physics", "seated_hips")


## How far his extrapolated centre of mass is outside his feet (m; 0 inside, -1 nothing stands),
## and the way back: [distance, Vector2 toward the feet].
func off_balance(pose: Dictionary, v: Vector3, on_l: bool, on_r: bool) -> Array:
	var pts := PackedVector2Array()
	for side: StringName in SIDES:
		if (side == &"l" and on_l) or (side == &"r" and on_r):
			for p: Vector3 in foot_points(pose, side):
				pts.append(Vector2(p.x, p.z))
	if pts.is_empty():
		return [-1.0, Vector2.ZERO]
	var cm := com(pose)
	var w0 := sqrt(dial("physics", "gravity") / maxf(cm.y, 0.3))
	var x := Vector2(cm.x + v.x / w0, cm.z + v.z / w0)
	var hull := Geometry2D.convex_hull(pts)
	var margin := dial("physics", "support_margin") + sole_r
	if hull.size() >= 4 and Geometry2D.is_point_in_polygon(x, hull):
		return [0.0, Vector2.ZERO]
	var best := INF
	var near := x
	for k in range(maxi(hull.size() - 1, 1)):
		var a := hull[k]
		var b := hull[mini(k + 1, hull.size() - 1)]
		var q := Geometry2D.get_closest_point_to_segment(x, a, b)
		if x.distance_to(q) < best:
			best = x.distance_to(q)
			near = q
	var d := best - margin
	if d <= 0.0:
		return [0.0, Vector2.ZERO]
	return [d, (near - x).normalized() * d]


## The hips' shift each frame that brings a long lean back over his feet (Vector2 per frame), and
## the frames he was off balance.
func balance_shift(c: Dictionary, ps: Array, on: Dictionary) -> Array:
	var n := ps.size()
	var fps: float = c.fps
	var coms := []
	for p: Dictionary in ps:
		coms.append(com(p))
	var need := []
	var off := []
	for i in n:
		var v: Vector3 = ((coms[mini(i + 1, n - 1)] as Vector3) - (coms[maxi(i - 1, 0)] as Vector3)) * fps / maxf(float(mini(i + 1, n - 1) - maxi(i - 1, 0)), 1.0)
		var ob := off_balance(ps[i], v, on.l[i], on.r[i])
		off.append(float(ob[0]) > 0.0)
		need.append(ob[1])
	var shift := []
	shift.resize(n)
	shift.fill(Vector2.ZERO)
	var allow := int(ceil(dial("physics", "allow_s") * fps))
	var out_frames := 0
	var i := 0
	while i < n:
		if not off[i]:
			i += 1
			continue
		var j := i
		while j < n and off[j]:
			j += 1
		if j - i > allow:
			out_frames += j - i
			for k in range(i, j):
				shift[k] = ((need[k] as Vector2) / maxf(dial("physics", "com_share"), 0.1)).limit_length(dial("physics", "max_shift"))
		i = j
	# Eased in and out (a triangle), so the hips never jump.
	var e := int(dial("physics", "shift_ease_frames"))
	var eased := []
	for k in n:
		var s := Vector2.ZERO
		var wsum := 0.0
		for m in range(-e, e + 1):
			var w := float(e + 1 - absi(m))
			s += (shift[clampi(k + m, 0, n - 1)] as Vector2) * w
			wsum += w
		eased.append(s / wsum)
	return [eased, out_frames]


# --- 4. The feet ----------------------------------------------------------------------------------

## The root's drift under the standing feet taken out (both standing: each half).
func hold_root(c: Dictionary, ps: Array, on: Dictionary) -> void:
	var n := ps.size()
	var offset := Vector3.ZERO
	var out := []
	out.append(c.root[0])
	for i in range(1, n):
		var drift := Vector3.ZERO
		var k := 0
		for side: StringName in SIDES:
			if on[side][i] and on[side][i - 1]:
				var lp: Array = low_point(ps[i - 1], side)
				var p0: Vector3 = lp[1]
				var p1: Vector3 = foot_points(ps[i], side)[lp[0]]
				drift += Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
				k += 1
		if k > 0:
			offset -= drift / float(k)
		out.append((c.root[i] as Vector3) + offset)
	c.root = out


## Where each ankle must be each frame and how its foot is turned (side -> [Array[Vector3],
## Array[Quaternion]]): a standing foot's lowest point held where it went down, its heading held
## (a planted foot doesn't twist on the floor; it may still roll heel to toe), its sole on the
## floor; a swinging sole never under it. From the reference poses `ps` (before the hips moved
## for balance), so the feet stay where they were. The heel or toe it stands on changes only when
## the other is lower by `switch` (a flat foot's two ends don't take turns).
func foot_targets(c: Dictionary, ps: Array, on: Dictionary) -> Dictionary:
	var n := ps.size()
	var blend := maxf(dial("contact", "blend_frames"), 1.0)
	var floor_y := dial("floor", "clearance")
	var switch := 0.006
	var out := {}
	for side: StringName in SIDES:
		var fid := StringName("foot_" + side)
		var s: Dictionary = anatomy.segments[fid]
		var ends := [s.a, s.b]
		var targets := []
		var turns := []
		var o := Vector2.ZERO
		var w := 0.0
		var lock_i := -1
		var lock_p := Vector2.ZERO
		var lock_yaw := 0.0
		var yaw_off := 0.0
		for i in n:
			var pose: Dictionary = ps[i]
			var g: Quaternion = pose.G[fid]
			var pts := foot_points(pose, side)
			var standing: bool = on[side][i]
			w = move_toward(w, 1.0 if standing else 0.0, 1.0 / blend)
			var yaw := _heading(g)
			var gi := g
			if standing:
				if lock_i < 0:
					lock_yaw = yaw + yaw_off
				yaw_off = angle_difference(yaw, lock_yaw)
			else:
				yaw_off = move_toward(yaw_off, 0.0, maxf(absf(yaw_off) / blend, 0.002))
			gi = (Quaternion(Vector3.UP, yaw_off) * g).normalized()
			# The ends as the held turn puts them (the ankle where it was).
			var ankle: Vector3 = pose.P[fid]
			var e0: Vector3 = ankle + gi * ((ends[0] as Vector3) - (pivot[fid] as Vector3))
			var e1: Vector3 = ankle + gi * ((ends[1] as Vector3) - (pivot[fid] as Vector3))
			var e := [e0, e1]
			var low := 0 if e0.y <= e1.y else 1
			if standing and lock_i >= 0 and low != lock_i and (e[lock_i] as Vector3).y - (e[low] as Vector3).y < switch:
				low = lock_i
			var p: Vector3 = e[low]
			var sole: float = minf(e0.y, e1.y) - sole_r
			if standing:
				if lock_i != low:
					lock_i = low
					lock_p = Vector2(p.x, p.z) + o
				o = lock_p - Vector2(p.x, p.z)
			else:
				lock_i = -1
				o = o.move_toward(Vector2.ZERO, maxf(o.length() / blend, 0.002))
			var dy := -sole * w
			if sole + dy < floor_y:
				dy = floor_y - sole
			targets.append(ankle + Vector3(o.x, dy, o.y))
			turns.append(gi)
		out[side] = [targets, turns]
	return out


## A turn's heading about the vertical (rad): where it sends -z, level.
static func _heading(g: Quaternion) -> float:
	var f := g * Vector3(0, 0, -1)
	return atan2(-f.x, -f.z)


## Two-bone IK: the thigh and shin turned so the ankle reaches `target`, the foot's turn kept
## (`locked`: a standing foot, which the bend limit holds to).
## Writes the frame's locals. Returns [how far it missed (m), how far the foot was let slide off
## its target (m), the knee's bend past the capture's (deg), the knee off the foot's line (deg)].
## The knee (Sean, #1683: the carry's knee buckled inward under the lock): its direction is a pole
## target, the knee over the foot, between the hip and the toes: the captured knee's own way
## where the leg is clearly bent and that way is within `knee.max_off_foot_deg` of the foot's
## line, else turned to it; and the leg may bend at most `knee.max_extra_bend_deg` past the
## captured bend to hold a lock: past that the foot slides back toward where the capture put it,
## never the knee folded (the tool must never make a leg worse than its capture).
func reach(q: Dictionary, pose: Dictionary, side: StringName, target: Vector3, foot_turn: Variant = null, locked := true) -> Array:
	var th := StringName("thigh_" + side)
	var sh := StringName("shin_" + side)
	var ft := StringName("foot_" + side)
	var H: Vector3 = pose.P[th]
	var K: Vector3 = pose.P[sh]
	var A: Vector3 = pose.P[ft]
	var g_ft: Quaternion = pose.G[ft] if foot_turn == null else foot_turn
	if A.distance_to(target) < 1e-4:
		q[ft] = ((pose.G[sh] as Quaternion).inverse() * g_ft).normalized()
		return [0.0, 0.0, 0.0, knee_off_foot(H, K, A, g_ft, ft)]
	var a: float = _thigh_len[side]
	var b: float = _shin_len[side]
	var bend_c := (K - H).angle_to(A - K)
	# The limit is on bending to hold a lock: a swinging leg lifted clear of the floor bends freely.
	var d_min := min_span(side, bend_c) if locked else 0.0
	var slid := 0.0
	# Slid level (its height kept: never under the floor) toward where the capture put it; if even
	# there the span is too short (the hips right over it), the knee bends as it must.
	var A_lvl := Vector3(A.x, target.y, A.z)
	if H.distance_to(target) < d_min - 1e-4 and H.distance_to(A_lvl) >= d_min:
		var lo := 0.0
		var hi := 1.0
		for k in 14:
			var mid := (lo + hi) * 0.5
			if H.distance_to(target.lerp(A_lvl, mid)) < d_min:
				lo = mid
			else:
				hi = mid
		var t2 := target.lerp(A_lvl, hi)
		slid = Vector2(t2.x - target.x, t2.z - target.z).length()
		target = t2
	elif H.distance_to(target) < d_min - 1e-4:
		# Hips right over it and they couldn't rise (the other leg needed them down): the foot keeps
		# the capture's own height rather than the knee folding (never worse than captured).
		var lo := 0.0
		var hi := 1.0
		for k in 14:
			var mid := (lo + hi) * 0.5
			if H.distance_to(target.lerp(A, mid)) < d_min:
				lo = mid
			else:
				hi = mid
		var t3 := target.lerp(A, hi)
		slid = target.distance_to(t3)
		target = t3
	var to := target - H
	var d := clampf(to.length(), absf(a - b) + 1e-3, a + b - 1e-4)
	var u := to.normalized()
	var pole := knee_pole(H, K, A, u, g_ft, ft)
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var K2 := H + u * x + pole * sqrt(maxf(a * a - x * x, 0.0))
	var rt := Quaternion((K - H).normalized(), (K2 - H).normalized())
	var g_th: Quaternion = rt * (pose.G[th] as Quaternion)
	var shin_dir := rt * (A - K)
	var A2 := H + u * d
	var rs := Quaternion(shin_dir.normalized(), (A2 - K2).normalized())
	var g_sh: Quaternion = rs * rt * (pose.G[sh] as Quaternion)
	var g_pe: Quaternion = pose.G[&"pelvis"]
	q[th] = (g_pe.inverse() * g_th).normalized()
	q[sh] = (g_th.inverse() * g_sh).normalized()
	q[ft] = (g_sh.inverse() * g_ft).normalized()
	var extra := rad_to_deg(maxf((K2 - H).angle_to(A2 - K2) - bend_c, 0.0))
	return [maxf(to.length() - d, 0.0), slid, extra, knee_off_foot(H, K2, A2, g_ft, ft)]


## The shortest hip-to-ankle span the lock may give a leg whose captured knee bends `bend_c` (rad).
## Near straight a few degrees barely shorten the leg, so the lock may take whichever is more:
## `knee.max_extra_bend_deg` past the capture or `knee.max_shorten` m off its span, but never more
## than `knee.max_extra_bend_cap_deg` past the capture nor past `knee.max_bend_deg` (unless the
## capture itself bends further).
func min_span(side: StringName, bend_c: float) -> float:
	var a: float = _thigh_len[side]
	var b: float = _shin_len[side]
	var span := func(bend: float) -> float: return sqrt(maxf(a * a + b * b + 2.0 * a * b * cos(bend), 0.0))
	var d_c: float = span.call(bend_c)
	var d_min := minf(d_c - dial("knee", "max_shorten"), span.call(bend_c + deg_to_rad(dial("knee", "max_extra_bend_deg"))))
	d_min = maxf(d_min, span.call(bend_c + deg_to_rad(dial("knee", "max_extra_bend_cap_deg"))))
	return maxf(d_min, minf(span.call(deg_to_rad(dial("knee", "max_bend_deg"))), d_c))


## The foot's line: where its toes point, as a direction (the foot segment's heel to toe, level-ish).
func foot_forward(g_ft: Quaternion, ft: StringName) -> Vector3:
	var s: Dictionary = anatomy.segments[ft]
	var along := g_ft * ((s.b as Vector3) - (s.a as Vector3))
	var level := Vector3(along.x, 0.0, along.z)
	return level.normalized() if level.length() > 1e-4 else along.normalized()


## The knee's direction off the (new) hip-to-ankle line `u`: the captured knee's own, as it stood
## off the captured hip-to-ankle line, where the capture is clearly bent (`knee.trust_bend_deg`);
## a nearly straight capture's direction is noise, so it blends to the foot's line, held within
## `knee.max_off_foot_deg` of it. (#1683: the knee's offset was read off the new line, so a straight
## leg whose foot the lock had moved looked bent, backward, and the knee was folded back and in.)
func knee_pole(H: Vector3, K: Vector3, A: Vector3, u: Vector3, g_ft: Quaternion, ft: StringName) -> Vector3:
	var f := foot_forward(g_ft, ft)
	var fp := f - u * f.dot(u)
	if fp.length() < 1e-4:
		var v := Vector3(0, 0, -1)
		fp = v - u * v.dot(u)
	fp = fp.normalized()
	var uc := (A - H).normalized()
	var cap := (K - H) - uc * (K - H).dot(uc)
	cap = cap - u * cap.dot(u)
	var bend := rad_to_deg((K - H).angle_to(A - K))
	var w := clampf(bend / maxf(dial("knee", "trust_bend_deg"), 1e-3), 0.0, 1.0)
	if cap.length() < 1e-5 or w <= 0.0:
		return fp
	var cn := cap.normalized()
	if w < 1.0:
		var lim := deg_to_rad(dial("knee", "max_off_foot_deg"))
		if fp.angle_to(cn) > lim:
			var axis := fp.cross(cn)
			cn = fp.rotated(axis.normalized(), lim) if axis.length() > 1e-6 else fp
	var p := fp.slerp(cn, w) if fp.dot(cn) > -0.999 else fp
	p = p - u * p.dot(u)
	return p.normalized() if p.length() > 1e-5 else fp


## Which way a knee points off its hip-to-ankle line (a unit vector, level-ish).
static func _knee_way(H: Vector3, K: Vector3, A: Vector3) -> Vector3:
	var u := (A - H).normalized()
	var k := (K - H) - u * (K - H).dot(u)
	return k.normalized() if k.length() > 1e-5 else Vector3.ZERO


## How far the knee sits off the foot's line (deg), seen down the hip-to-ankle line; 0 for a leg
## too straight for it to mean anything (under 10 degrees of bend).
func knee_off_foot(H: Vector3, K: Vector3, A: Vector3, g_ft: Quaternion, ft: StringName) -> float:
	if rad_to_deg((K - H).angle_to(A - K)) < 10.0:
		return 0.0
	var u := (A - H).normalized()
	var f := foot_forward(g_ft, ft)
	var fp := f - u * f.dot(u)
	var kp := (K - H) - u * (K - H).dot(u)
	if fp.length() < 1e-4 or kp.length() < 1e-4:
		return 0.0
	return rad_to_deg(fp.angle_to(kp))


## Where the take's floor is (m, negative: sunk): the median height of the standing soles. A take
## that sits low or high on our rig as a whole (the capture's floor and ours disagree) is moved by it
## before any foot is locked, so the lock holds feet where they were put down and doesn't bend
## the knees to lift sunk soles (#1683: the carry's soles were 3-5 cm under, its knees folded).
func floor_offset(ps: Array, on: Dictionary) -> float:
	var hs: Array = []
	for i in ps.size():
		for side: StringName in SIDES:
			if on[side][i]:
				hs.append(float(low_point(ps[i], side)[2]))
	if hs.is_empty():
		return 0.0
	hs.sort()
	return hs[hs.size() / 2]


## The balance filter's shifts held to what the standing legs can follow (#1683: the carry's hips
## moved 15 cm over held feet, so one leg couldn't reach and the other folded): each frame's shift
## scaled down until every standing foot's target is within `knee.reach_share` of its leg's reach
## from the shifted hip, the scales eased over the contact blend. Returns the shifts.
func reachable_shifts(c: Dictionary, ps: Array, on: Dictionary, targets: Dictionary, shifts: Array) -> Array:
	var n: int = shifts.size()
	var scale := []
	var share := dial("knee", "reach_share")
	for i in n:
		var sh: Vector2 = shifts[i]
		if sh.length() < 1e-4:
			scale.append(1.0)
			continue
		var ok := func(k: float) -> bool:
			for side: StringName in SIDES:
				if not on[side][i]:
					continue
				var H: Vector3 = (ps[i] as Dictionary).P[StringName("thigh_" + side)] + Vector3(sh.x, 0.0, sh.y) * k
				var T: Vector3 = targets[side][0][i]
				if H.distance_to(T) > share * (float(_thigh_len[side]) + float(_shin_len[side])):
					return false
			return true
		if ok.call(1.0):
			scale.append(1.0)
			continue
		var lo := 0.0
		var hi := 1.0
		for k in 12:
			var mid := (lo + hi) * 0.5
			if ok.call(mid):
				lo = mid
			else:
				hi = mid
		scale.append(lo)
	var neg := []
	for v in scale:
		neg.append(float(v) - 1.0)
	var eased := _ease_window(neg, int(dial("contact", "blend_frames")), false)
	var out := []
	for i in n:
		out.append((shifts[i] as Vector2) * (1.0 + float(eased[i])))
	return out


## How far the hips must move each frame (m, eased): down where a leg can't reach its target
## (Kovar et al.), up where holding a target would fold a knee past its bend limit (min_span,
## #1683): the hips a little high rather than the knee folded, only as far as every leg still
## reaches; what's still short, the foot slides (reach).
func hip_drops(c: Dictionary, targets: Dictionary, on := {}) -> Array:
	var n: int = c.frames.size()
	var raw := []
	var raw_up := []
	for i in n:
		var pose := fk(c.frames[i], c.root[i], c.hips[i])
		var drop := 0.0
		var rise := 0.0
		var rise_max := INF
		for side: StringName in SIDES:
			var H: Vector3 = pose.P[StringName("thigh_" + side)]
			var K: Vector3 = pose.P[StringName("shin_" + side)]
			var A: Vector3 = pose.P[StringName("foot_" + side)]
			var T: Vector3 = targets[side][0][i]
			var r: float = _thigh_len[side] + _shin_len[side] - 0.004
			var horiz := Vector2(T.x - H.x, T.z - H.z).length()
			if H.distance_to(T) > r:
				if horiz < r:
					drop = minf(drop, T.y + sqrt(r * r - horiz * horiz) - H.y)
			if horiz < r:
				rise_max = minf(rise_max, T.y + sqrt(r * r - horiz * horiz) - H.y)
			var dm := min_span(side, (K - H).angle_to(A - K))
			if (on.is_empty() or on[side][i]) and H.distance_to(T) < dm and horiz < dm:
				rise = maxf(rise, T.y + sqrt(dm * dm - horiz * horiz) - H.y)
		# Where one leg wants the hips down and the other up, the knee wins: the hips rise and the
		# reaching foot falls a little short (it lifts for those frames) rather than a knee folding.
		var up := clampf(rise if drop < 0.0 else minf(rise, rise_max), 0.0, dial("knee", "max_hip_rise"))
		raw.append(drop if up <= 0.0 else 0.0)
		raw_up.append(up)
	var e := int(dial("contact", "blend_frames"))
	var down := _ease_window(raw, e, false)
	var up := _ease_window(raw_up, e, true)
	var out := []
	for i in n:
		out.append(float(down[i]) + float(up[i]))
	return out


## The window's extreme (the least for drops, the most for rises), then averaged: it moves before
## it's needed and back after.
static func _ease_window(raw: Array, e: int, most: bool) -> Array:
	var n := raw.size()
	var ext := []
	for i in n:
		var m := 0.0
		for k in range(i - e, i + e + 1):
			var v: float = raw[clampi(k, 0, n - 1)]
			m = maxf(m, v) if most else minf(m, v)
		ext.append(m)
	var eased := []
	for i in n:
		var s := 0.0
		for k in range(i - e, i + e + 1):
			s += ext[clampi(k, 0, n - 1)]
		eased.append(s / float(2 * e + 1))
	return eased


# --- Measures --------------------------------------------------------------------------------------

## What a clip's faults measure: foot slide while standing (m, both feet), the fastest slide
## (m/s), the deepest sole under the floor (m) and frames under by over 1 cm, jitter (the joints'
## mean angular acceleration, rad/s^2), snap (the fastest joint's peak speed, rad/s), frames
## off balance for longer than a stumble.
func measure(c: Dictionary, on: Dictionary) -> Dictionary:
	var ps := poses(c)
	var n := ps.size()
	var fps: float = c.fps
	var slide := 0.0
	var slide_peak := 0.0
	var deepest := 0.0
	var under := 0
	for i in n:
		for side: StringName in SIDES:
			var lp := low_point(ps[i], side)
			deepest = maxf(deepest, -float(lp[2]))
			if float(lp[2]) < -0.01:
				under += 1
			if i > 0 and on[side][i] and on[side][i - 1]:
				var lp0 := low_point(ps[i - 1], side)
				var p0: Vector3 = lp0[1]
				var p1: Vector3 = foot_points(ps[i], side)[lp0[0]]
				var s := Vector2(p1.x - p0.x, p1.z - p0.z).length()
				slide += s
				slide_peak = maxf(slide_peak, s * fps)
	var acc := 0.0
	var cnt := 0
	var snap := 0.0
	var snap_seg := &""
	for sid: StringName in order:
		var w_prev := Vector3.ZERO
		for i in range(1, n):
			var q0: Quaternion = c.frames[i - 1].get(sid, Quaternion.IDENTITY)
			var q1: Quaternion = c.frames[i].get(sid, Quaternion.IDENTITY)
			var rel := q0.inverse() * q1
			if rel.w < 0.0:
				rel = -rel
			var w := rel.get_axis() * rel.get_angle() * fps if rel.get_angle() > 1e-6 else Vector3.ZERO
			if w.length() > snap:
				snap = w.length()
				snap_seg = sid
			if i > 1:
				acc += (w - w_prev).length() * fps
				cnt += 1
			w_prev = w
	var bal: Array = balance_shift(c, ps, on) if not seated(c) else [[], 0]
	var so := soles(ps, on, fps)
	return {"heel_up_runs": so.heel_up, "stance_runs": so.runs, "sole_flattest_deg": so.flattest, "sole_worst_deg": so.worst,
		"slide_m": snappedf(slide, 0.001), "slide_peak_mps": snappedf(slide_peak, 0.01),
		"under_floor_m": snappedf(deepest, 0.001), "under_frames": under,
		"jitter": snappedf(acc / maxf(cnt, 1), 0.1), "snap_rad_s": snappedf(snap, 0.01), "snap_segment": String(snap_seg),
		"off_balance_frames": bal[1], "frames": n}


## The sole's pitch (degrees): heel over toe, + toes down (on tiptoe), - toes up.
func sole_pitch(pose: Dictionary, side: StringName) -> float:
	var e := foot_points(pose, side)
	var h: Vector3 = e[0]
	var t: Vector3 = e[1]
	return rad_to_deg(atan2(h.y - t.y, Vector2(h.x - t.x, h.z - t.z).length()))


## The sole's roll (degrees): + on its outside edge (the inner edge up), - on its inside edge.
func sole_roll(pose: Dictionary, side: StringName) -> float:
	var out := Vector3.RIGHT if side == &"r" else Vector3.LEFT
	var lat: Vector3 = (pose.G[StringName("foot_" + side)] as Quaternion) * out
	return -rad_to_deg(asin(clampf(lat.y, -1.0, 1.0)))


## Heels down and soles flat (#1728; Sean on #1739: not on their outside edges): in each stance (a
## run of standing frames) the sole comes flat to the floor, along and across, somewhere between heel
## strike and heel rise; a frame's tilt is the more of its pitch and its roll. {"runs": stances, "heel_up": {side: stances whose
## flattest frame is still over `dial("contact", "flat_deg")` off the floor (on tiptoe, or toes up
## the whole stance)}, "flattest": the median stance's flattest pitch (deg), "worst": the worst's}.
## A touch shorter than `stance_min_s` (a toe brushing down at a push-off, a take's first frames) isn't
## a stance and isn't judged.
func soles(ps: Array, on: Dictionary, fps := 30.0) -> Dictionary:
	var limit := dial("contact", "flat_deg")
	var shortest := maxi(int(ceil(dial("contact", "stance_min_s") * fps)), 1)
	var flat := []
	var up := {}
	for side: StringName in SIDES:
		up[String(side)] = 0
		var best := INF
		var best_signed := 0.0
		var run := 0
		for i in ps.size() + 1:
			var standing: bool = i < ps.size() and on[side][i]
			if standing:
				run += 1
				var p := sole_pitch(ps[i], side)
				var ro := sole_roll(ps[i], side)
				if absf(ro) > absf(p):
					p = ro
				if absf(p) < best:
					best = absf(p)
					best_signed = p
			elif best < INF:
				if run >= shortest:
					flat.append(best_signed)
					if best > limit:
						up[String(side)] += 1
				best = INF
				run = 0
	var mags := flat.map(func(x: float) -> float: return absf(x))
	mags.sort()
	var worst := 0.0
	for x: float in flat:
		if absf(x) > absf(worst):
			worst = x
	return {"runs": flat.size(), "heel_up": up,
		"flattest": snappedf(mags[mags.size() / 2], 0.1) if not mags.is_empty() else 0.0,
		"worst": snappedf(worst, 0.1)}


## A measured clip's stances on tiptoe that its capture doesn't explain: `note` is the take's notes,
## whose "tiptoe" names the feet that truly stand on their toes in the capture (true for both, or
## "l"/"r"; knock_door's back foot is on its ball as it reaches up: its ankle 11 cm over rest).
static func tiptoe_runs(m: Dictionary, note := {}) -> int:
	var t: Variant = note.get("tiptoe", false)
	var n := 0
	var up: Dictionary = m.get("heel_up_runs", {})
	for side: String in up:
		if not (t is bool and t) and not (t is String and t == side):
			n += int(up[side])
	return n


# --- A kick kept low (Sean, #1739: "not some ninja kick, more of a swipe or low kick to the chair legs") ---

## The `side` leg's kick lowered so its ankle rises at most `top_m` over its standing height: in every
## frame where that foot is up (its ankle over `lift_m`), the ankle is reached (the leg's two-bone
## `reach`, unlocked: a swinging leg) to the same place over the floor at the height lift + (rise -
## lift) x k, k the one scale that takes the clip's highest rise to `top_m`, the foot kept turned as
## captured. So the swing keeps its timing and its line across the floor, only low: the knee opens
## where the capture folded it to lift the boot, and past a straight leg's reach the boot comes
## in along its line rather than stay high. The standing leg, the trunk and the root are
## untouched. Returns {"peak_m": before, "top_m": after, "frames": how many reached}.
func low_kick(c: Dictionary, side: StringName, top_m: float, lift_m := 0.05) -> Dictionary:
	var ft := StringName("foot_" + side)
	var ps := poses(c)
	var peak := 0.0
	for p: Dictionary in ps:
		peak = maxf(peak, (p.P[ft] as Vector3).y - ankle_rest)
	if peak <= top_m:
		return {"peak_m": snappedf(peak, 0.001), "top_m": snappedf(peak, 0.001), "frames": 0}
	var k := (top_m - lift_m) / (peak - lift_m)
	var n := 0
	var top := 0.0
	for i in c.frames.size():
		var p: Dictionary = ps[i]
		var A: Vector3 = p.P[ft]
		var rise := A.y - ankle_rest
		if rise > lift_m:
			var want := ankle_rest + lift_m + (rise - lift_m) * k
			var t := Vector3(A.x, want, A.z)
			# Past a straight leg's reach the boot comes in toward him along its line, its height kept.
			var H: Vector3 = p.P[StringName("thigh_" + side)]
			var span: float = (_thigh_len[side] + _shin_len[side]) * 0.995
			var dy := want - H.y
			var flat := Vector2(A.x - H.x, A.z - H.z)
			if H.distance_to(t) > span and absf(dy) < span and flat.length() > 1e-4:
				flat = flat.normalized() * sqrt(span * span - dy * dy)
				t = Vector3(H.x + flat.x, want, H.z + flat.y)
			reach(c.frames[i], p, side, t, null, false)
			n += 1
		top = maxf(top, (fk(c.frames[i], c.root[i], c.hips[i]).P[ft] as Vector3).y - ankle_rest)
	return {"peak_m": snappedf(peak, 0.001), "top_m": snappedf(top, 0.001), "frames": n}

# --- The whole pass --------------------------------------------------------------------------------

## The clip `d` (its JSON) cleaned: {"clip": the JSON to write, "report": before, after, what was
## done}. `opts`: "balance": false (he leans on something: a wall, a bar), "seated": true/false
## (else from his hips), "jitter": false, "feet": false.
func clean(d: Dictionary, opts := {}) -> Dictionary:
	var c := read(d)
	var n: int = c.frames.size()
	if n < 4:
		return {"clip": d, "report": {"skipped": "too short"}}
	var on0 := contacts(c, poses(c))
	var before := measure(c, on0)
	var done := {}
	if opts.get("jitter", true):
		smooth(c)
		done["jitter"] = true
	var ps := poses(c)
	var on := contacts(c, ps)
	done["flights_mended"] = mend_flights(c, ps, on)
	var sit: bool = opts.get("seated", seated(c))
	done["seated"] = sit
	if opts.get("feet", true):
		hold_root(c, ps, on)
		ps = poses(c)
	if opts.get("feet", true) and dial("floor", "settle") > 0.0:
		var sink := floor_offset(ps, on)
		if absf(sink) > 0.005:
			for i in n:
				if c.hips[i] >= 0.0:
					c.hips[i] = float(c.hips[i]) - sink / leg
			ps = poses(c)
		done["floor_raised_m"] = snappedf(-sink, 0.001)
	var ref := ps
	var off := 0
	var targets := foot_targets(c, ref, on) if opts.get("feet", true) else {}
	if opts.get("balance", true) and not sit:
		var bs := balance_shift(c, ps, on)
		off = bs[1]
		var shifts: Array = bs[0]
		if not targets.is_empty():
			shifts = reachable_shifts(c, ref, on, targets, shifts)
		for i in n:
			var s: Vector2 = shifts[i]
			c.root[i] = (c.root[i] as Vector3) + Vector3(s.x, 0.0, s.y)
	done["balance_frames_moved"] = off
	var missed := 0.0
	if opts.get("feet", true):
		var lowered := 0.0
		var raised := 0.0
		var total := []
		total.resize(n)
		total.fill(0.0)
		for k in 2:  # twice: the first pass's eased drops can crowd a close leg on the frames beside
			var drops := hip_drops(c, targets, on)
			for i in n:
				if c.hips[i] >= 0.0 and absf(drops[i]) > 1e-5:
					c.hips[i] = float(c.hips[i]) + float(drops[i]) / leg
					total[i] = float(total[i]) + float(drops[i])
		for i in n:
			lowered = minf(lowered, total[i])
			raised = maxf(raised, total[i])
		done["hips_lowered_m"] = snappedf(-lowered, 0.001)
		done["hips_raised_m"] = snappedf(raised, 0.001)
		var slid := 0.0
		var slid_frames := 0
		var extra := 0.0
		var extra_swing := 0.0
		var off_before := 0.0
		var off_after := 0.0
		var worse := 0.0
		for i in n:
			var q: Dictionary = c.frames[i]
			for side: StringName in SIDES:
				var pose := fk(q, c.root[i], c.hips[i])
				var ft := StringName("foot_" + side)
				var r: Array = reach(q, pose, side, targets[side][0][i], targets[side][1][i], on[side][i])
				missed = maxf(missed, r[0])
				if r[1] > 0.0005:
					slid += r[1]
					slid_frames += 1
				if on[side][i]:
					extra = maxf(extra, r[2])
				else:
					extra_swing = maxf(extra_swing, r[2])
				if on[side][i]:  # a standing leg's knee: off its foot, or turned from the capture's way
					var Hc: Vector3 = pose.P[StringName("thigh_" + side)]
					var Kc: Vector3 = pose.P[StringName("shin_" + side)]
					var Ac: Vector3 = pose.P[ft]
					off_before = maxf(off_before, knee_off_foot(Hc, Kc, Ac, pose.G[ft], ft))
					off_after = maxf(off_after, r[3])
					if rad_to_deg((Kc - Hc).angle_to(Ac - Kc)) >= 15.0:
						var p2 := fk(q, c.root[i], c.hips[i])
						worse = maxf(worse, _knee_way(Hc, Kc, Ac).angle_to(_knee_way(p2.P[StringName("thigh_" + side)], p2.P[StringName("shin_" + side)], p2.P[ft])))
		done["ik_missed_m"] = snappedf(missed, 0.001)
		done["knee_let_slide_m"] = snappedf(slid, 0.001)
		done["knee_let_slide_frames"] = slid_frames
		done["knee_extra_bend_deg"] = snappedf(extra, 0.1)
		done["knee_extra_bend_swing_deg"] = snappedf(extra_swing, 0.1)
		done["knee_off_foot_deg"] = [snappedf(off_before, 0.1), snappedf(off_after, 0.1)]
		done["knee_turned_deg"] = snappedf(rad_to_deg(worse), 0.1)
	var after := measure(c, on)
	var stood := {}
	for side: StringName in SIDES:
		stood[side] = (on[side] as Array).count(true)
	done["standing_frames"] = stood
	return {"clip": write(d, c), "report": {"before": before, "after": after, "done": done}}
