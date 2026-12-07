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


func _init(over := {}) -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIALS_PATH))
	dials = d if d is Dictionary else {}
	_merge(dials, over)
	anatomy = Anatomy.shared()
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
			var a: Vector3 = (low_point(ps[maxi(i - 1, 0)], side)[1])
			var b: Vector3 = (low_point(ps[mini(i + 1, n - 1)], side)[1])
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


## Two-bone IK: the thigh and shin turned so the ankle reaches `target`, the knee in its own plane,
## the foot's turn kept. Writes the frame's locals. Returns how far it missed (m).
func reach(q: Dictionary, pose: Dictionary, side: StringName, target: Vector3, foot_turn: Variant = null) -> float:
	var th := StringName("thigh_" + side)
	var sh := StringName("shin_" + side)
	var ft := StringName("foot_" + side)
	var H: Vector3 = pose.P[th]
	var K: Vector3 = pose.P[sh]
	var A: Vector3 = pose.P[ft]
	var g_ft: Quaternion = pose.G[ft] if foot_turn == null else foot_turn
	if A.distance_to(target) < 1e-4:
		q[ft] = ((pose.G[sh] as Quaternion).inverse() * g_ft).normalized()
		return 0.0
	var a: float = _thigh_len[side]
	var b: float = _shin_len[side]
	var to := target - H
	var d := clampf(to.length(), absf(a - b) + 1e-3, a + b - 1e-4)
	var u := to.normalized()
	var pole := (K - H) - u * (K - H).dot(u)
	if pole.length() < 1e-4:
		pole = (pose.G[&"pelvis"] as Quaternion) * Vector3(0, 0, -1)
		pole = pole - u * pole.dot(u)
	pole = pole.normalized()
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var K2 := H + u * x + pole * sqrt(maxf(a * a - x * x, 0.0))
	var rt := Quaternion((K - H).normalized(), (K2 - H).normalized())
	var g_th: Quaternion = rt * (pose.G[th] as Quaternion)
	var shin_dir := rt * (A - K)
	var rs := Quaternion(shin_dir.normalized(), (H + u * d - K2).normalized())
	var g_sh: Quaternion = rs * rt * (pose.G[sh] as Quaternion)
	var g_pe: Quaternion = pose.G[&"pelvis"]
	q[th] = (g_pe.inverse() * g_th).normalized()
	q[sh] = (g_th.inverse() * g_sh).normalized()
	q[ft] = (g_sh.inverse() * g_ft).normalized()
	return maxf(to.length() - d, 0.0)


## How far the hips must come down each frame for both legs to reach (m, <= 0), eased.
func hip_drops(c: Dictionary, targets: Dictionary) -> Array:
	var n: int = c.frames.size()
	var raw := []
	for i in n:
		var pose := fk(c.frames[i], c.root[i], c.hips[i])
		var drop := 0.0
		for side: StringName in SIDES:
			var H: Vector3 = pose.P[StringName("thigh_" + side)]
			var T: Vector3 = targets[side][0][i]
			var r: float = _thigh_len[side] + _shin_len[side] - 0.004
			if H.distance_to(T) > r:
				var horiz := Vector2(T.x - H.x, T.z - H.z).length()
				if horiz < r:
					drop = minf(drop, T.y + sqrt(r * r - horiz * horiz) - H.y)
		raw.append(drop)
	var out := []
	var e := int(dial("contact", "blend_frames"))
	for i in n:
		var m := 0.0
		for k in range(i - e, i + e + 1):
			m = minf(m, raw[clampi(k, 0, n - 1)])
		out.append(m)
	# The window's minimum, then averaged: it comes down before it's needed and up after.
	var eased := []
	for i in n:
		var s := 0.0
		for k in range(i - e, i + e + 1):
			s += out[clampi(k, 0, n - 1)]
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
	return {"slide_m": snappedf(slide, 0.001), "slide_peak_mps": snappedf(slide_peak, 0.01),
		"under_floor_m": snappedf(deepest, 0.001), "under_frames": under,
		"jitter": snappedf(acc / maxf(cnt, 1), 0.1), "snap_rad_s": snappedf(snap, 0.01), "snap_segment": String(snap_seg),
		"off_balance_frames": bal[1], "frames": n}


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
	var ref := ps
	var off := 0
	if opts.get("balance", true) and not sit:
		var bs := balance_shift(c, ps, on)
		off = bs[1]
		for i in n:
			var s: Vector2 = bs[0][i]
			c.root[i] = (c.root[i] as Vector3) + Vector3(s.x, 0.0, s.y)
	done["balance_frames_moved"] = off
	var missed := 0.0
	if opts.get("feet", true):
		var targets := foot_targets(c, ref, on)
		var drops := hip_drops(c, targets)
		var lowered := 0.0
		for i in n:
			if c.hips[i] >= 0.0 and drops[i] < 0.0:
				c.hips[i] = float(c.hips[i]) + float(drops[i]) / leg
				lowered = minf(lowered, drops[i])
		done["hips_lowered_m"] = snappedf(-lowered, 0.001)
		for i in n:
			var q: Dictionary = c.frames[i]
			for side: StringName in SIDES:
				var pose := fk(q, c.root[i], c.hips[i])
				missed = maxf(missed, reach(q, pose, side, targets[side][0][i], targets[side][1][i]))
		done["ik_missed_m"] = snappedf(missed, 0.001)
	var after := measure(c, on)
	var stood := {}
	for side: StringName in SIDES:
		stood[side] = (on[side] as Array).count(true)
	done["standing_frames"] = stood
	return {"clip": write(d, c), "report": {"before": before, "after": after, "done": done}}
