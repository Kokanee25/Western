class_name WreckBreaks
extends RefCounted
## What breaks in a wreck off a bridge (#1399, the landing's step 3): each part from its own blow,
## nothing scripted. The force on a part is read as an 1870s part would feel it: what the contacts on
## it push (their impulses) and what its own way asks of its fastening (its mass times its point's
## change of speed, less gravity), both over `BLOW_S`, against the published strength of what holds
## it (TrainTuning's "What breaks" group, each figure cited there):
##   - a car of boards splits across where its frame's bending passes its sills' (and, sagging, its
##     truss rods') moment: the car as a beam, the contacts' forces on it and its own inertia spread
##     along it (Euler-Bernoulli's statics: M(u) = the forces before u times their arm, less the
##     inertia's), at the point the moment is greatest;
##   - a truck tears from its car when its king bolt's shear and pull (the force its car must put on
##     it to take it along, its wheels' contacts counted) pass the bolt's, and is thrown on with its
##     wheels at the speed it had;
##   - a thrown truck's wheel comes off its axle when the push along the axle passes the press fit;
##   - the engine's stack, dome and cab are torn off by a strike past their fastening, the boiler off
##     its saddle by its own way, and its shell splits under a crush past its seam (an event, for the
##     fire and steam's step).
## A part torn is a body of its own (its shapes and the model's triangles there), going as it went the
## blow before; one is built a tick (`_queue`), as the jackknife's sections are.

const BLOW_S := 4.0 / 60.0
## (its speeds from where it was: the first two samples' and the last two's, 0.05 s apart)
## A body's middle going faster than this (m/s) between two ticks, or turning faster than 15 rad/s
## (a falling car's centre comes down at ~22 m/s from the deck, ~30 with the train's way), was moved by hand (a test, a
## load, Ground.rescue lifting it out of the earth), not by the wreck: its blow is read afresh.
const MOVED_BY_HAND := 40.0
## A part's contact closing this fast (m/s) at the blow's start struck it (`_struck`).
const STRUCK_MS := 2.0
## (after a part's torn, it and what it came off pass through each other this long, s: it starts
## inside it)
const APART_S := 0.3

var w: TrainWreck
var tuning: TrainTuning
## Body index -> [[t, [[shape owner node, point (world), normal (world)], ...]], ...] over BLOW_S.
var _hits := {}
## Body index -> [[t, its transform, its inertia (world)], ...] over BLOW_S.
var _motion := {}
var _queue: Array[Dictionary] = []
## Body index -> the time till which it isn't read: moved by hand (`moved_by_hand`).
var _by_hand := {}
## Body index -> [the time, its contacts' forces then] (`_forces`, once a tick).
var _fit := {}
var _apart: Array[Array] = []
## Body index -> the engine's shell split (once).
var split := {}
## Body index (a whole car of boards) -> its greatest bending moment so far / what holds it (the lab).
var worst_bend := {}


func _init(wreck: TrainWreck) -> void:
	w = wreck
	tuning = wreck.tuning


## Body i's contacts and motion this tick (read before the rest of the wreck's tick moves anything).
func read(i: int, rb: RigidBody3D) -> void:
	var t := w.time
	if t < float(_by_hand.get(i, -1.0)):
		_motion.erase(i)
		_hits.erase(i)
		return
	var st := PhysicsServer3D.body_get_direct_state(rb.get_rid())
	if st == null:
		return
	var tick := []
	for k in st.get_contact_count():
		var idx := st.get_contact_local_shape(k)
		var owner_id := rb.shape_find_owner(idx)
		if owner_id < 0:
			continue
		tick.append([rb.shape_owner_get_owner(owner_id), st.get_contact_local_position(k), st.get_contact_local_normal(k)])
	var h: Array = _hits.get_or_add(i, [])
	if not h.is_empty() and float(h[-1][0]) > t - 0.5 / Engine.physics_ticks_per_second:
		h.pop_back()  # (read twice in a tick: the later reading stands)
	h.append([t, tick])
	while h.size() > 1 and float(h[0][0]) < t - BLOW_S + 0.001:
		h.pop_front()
	var m: Array = _motion.get_or_add(i, [])
	if not m.is_empty() and ((rb.global_transform.origin - (m[-1][1] as Transform3D).origin).length() > MOVED_BY_HAND * maxf(t - float(m[-1][0]), 1.0 / 60.0) \
			or _spin_of(m[-1], [t, rb.global_transform]).length() > 15.0):
		m.clear()
		_hits.erase(i)
	if not m.is_empty() and float(m[-1][0]) > t - 0.5 / Engine.physics_ticks_per_second:
		m.pop_back()
	m.append([t, rb.global_transform, st.inverse_inertia_tensor.inverse()])
	while m.size() > 1 and float(m[0][0]) < t - BLOW_S - 0.001:
		m.pop_front()


## Body i set somewhere by hand (a test, a load): its moves for the next few ticks aren't blows (the
## physics takes a transform set by hand on its next step, after a history cleared at once).
func moved_by_hand(i: int) -> void:
	_by_hand[i] = w.time + BLOW_S
	_motion.erase(i)
	_hits.erase(i)


## Every body's checks, then one part torn (built) a tick.
func tick() -> void:
	for k in range(_apart.size() - 1, -1, -1):
		var a: Array = _apart[k]
		if w.time > float(a[2]):
			if is_instance_valid(a[0]) and is_instance_valid(a[1]):
				(a[0] as PhysicsBody3D).remove_collision_exception_with(a[1])
				(a[1] as PhysicsBody3D).remove_collision_exception_with(a[0])
			_apart.remove_at(k)
	for i in w.bodies.size():
		var rb := w.body(i)
		if rb == null or rb.freeze or rb.sleeping or not _motion.has(i) or (_motion[i] as Array).size() < 5 \
				or w.time - float(_motion[i][0][0]) < BLOW_S - 0.001:
			continue  # (a whole blow's window read first)
		var b: Dictionary = w.bodies[i]
		if b.part == "whole" and not w.landed.has(i):
			continue  # (on the deck, or on the way down: what breaks is the landing's. In the air the
			# blows read are Jolt stopping it a tick on the bridge's timber before `_strike` gives the speed
			# back, and the couplers held in the air (A): they tore trucks and boilers mid-fall, #1399.)
		if b.part == "whole" and b.kind in TrainWreck.BREAKS and not w.telescoped.has(i):
			_sills(i, rb)
		if b.kind != &"engine" and String(b.part) in ["whole", "front", "back"]:
			_trucks(i, rb)
		if b.part == "truck":
			_wheels(i, rb)
		if b.kind == &"engine" and b.part == "whole":
			_engine(i, rb)
	if not _queue.is_empty():
		var q: Dictionary = _queue.pop_front()
		if w.body(int(q.i)) != null:
			q.fn.call(q)


## The force over the blow on a part of body i: its mass m at its point p (world), the shapes it has
## (their contacts' share), as what its body must put on it to take it along: m (a - g) - F_contacts.
func _on_part(i: int, rb: RigidBody3D, m: float, p: Vector3, shapes: Array, struck_only := false) -> Vector3:
	var at := rb.global_transform.affine_inverse() * p
	var f := m * (_point_acc(i, at) - Vector3.DOWN * 9.81)
	if not shapes.is_empty() and (not struck_only or _struck(i, rb, shapes)):
		f -= _contact_force(i, rb, shapes)
	return f


## Whether any of `shapes` struck what it touches over the blow: one of its contact points closing on
## it at STRUCK_MS or more at the blow's start (from where the body went). A part only touching when
## its body's stopped by something else isn't struck: the shared-out pushes gave a cab resting on
## nothing hard a share of the engine's set-down.
func _struck(i: int, rb: RigidBody3D, shapes: Array) -> bool:
	var mo: Array = _motion[i]
	var inv := rb.global_transform.affine_inverse()
	for c: Array in _forces(i, rb):
		if not c[0] in shapes:
			continue
		var into := -(c[2] as Vector3).normalized()  # (the push is out of what it struck)
		if _point_v(mo[0], mo[1], inv * (c[1] as Vector3)).dot(into) >= STRUCK_MS:
			return true
	return false


## What the contacts on `shapes` push body i with over the blow, N (world).
func _contact_force(i: int, rb: RigidBody3D, shapes: Array) -> Vector3:
	var f := Vector3.ZERO
	for c: Array in _forces(i, rb):
		if c[0] in shapes:
			f += c[2] as Vector3
	return f


## The contacts' forces on body i over the blow: [[shape owner, point (world), force (world)], ...].
## (Jolt's own contact impulses read ~170 times a resting engine's weight here, so they aren't used.)
## What all of them together put on it is its change of momentum less its weight, F = M (a - g), and
## of its spin about its centre of mass, T = d(I w)/dt (Newton and Euler, over the blow). That is
## shared among the points it touches as pushes along their normals, none pulling (a contact only
## pushes), the least that give both: min |A p - [F; T]|^2 + e |p|^2, p >= 0, by projected gradient.
## Only for a real blow (past twice its weight, or the turn it would give a metre off): resting, or
## rolling and sliding, nothing it touches is struck.
func _forces(i: int, rb: RigidBody3D) -> Array:
	var cached: Array = _fit.get(i, [])
	if not cached.is_empty() and float(cached[0]) == w.time:
		return cached[1]
	var out := []
	var mo: Array = _motion[i]
	var big := rb.mass * (_point_acc(i, rb.center_of_mass) - Vector3.DOWN * 9.81)
	var inertia: Basis = mo[-1][2]
	var spin := inertia * (_spin_of(mo[-2], mo[-1]) - _spin_of(mo[0], mo[1])) / _mid_span(mo)
	var weight := rb.mass * 9.81
	if big.length() > 2.0 * weight or spin.length() > 2.0 * weight:
		var com := rb.global_transform * rb.center_of_mass
		# The points (one a shape a 10 cm cell over the blow's ticks), each normal into the body.
		var seen := {}
		var pts := []
		for tk: Array in _hits.get(i, []):
			for c: Array in tk[1]:
				var key := [c[0], Vector3i(((c[1] as Vector3) * 10.0).round())]
				if seen.has(key):
					continue
				seen[key] = true
				var n := (c[2] as Vector3).normalized()
				if n.dot(com - (c[1] as Vector3)) < 0.0:
					n = -n
				pts.append([c[0], c[1], n, ((c[1] as Vector3) - com).cross(n)])
		var p := _pushes(pts, big, spin)
		for k in pts.size():
			out.append([pts[k][0], pts[k][1], (pts[k][2] as Vector3) * p[k]])
	_fit[i] = [w.time, out]
	return out


## The pushes p_k >= 0 along normals n_k (with moments m_k = r_k x n_k) nearest to giving force F and
## moment T: projected gradient on |sum p_k n_k - F|^2 + |sum p_k m_k - T|^2 + e |p|^2.
static func _pushes(pts: Array, f: Vector3, t: Vector3) -> PackedFloat64Array:
	var n := pts.size()
	var p := PackedFloat64Array()
	p.resize(n)
	if n == 0:
		return p
	var lip := 0.0
	for c: Array in pts:
		lip += 1.0 + (c[3] as Vector3).length_squared()
	var step := 1.0 / maxf(lip, 1.0e-6)
	var eps := 1.0e-3 * lip / n
	# A start that already carries F: shared evenly over the points it faces.
	var face := 0.0
	for c: Array in pts:
		face += maxf((c[2] as Vector3).dot(f.normalized()), 0.0)
	for k in n:
		p[k] = maxf((pts[k][2] as Vector3).dot(f.normalized()), 0.0) / maxf(face, 1.0e-6) * f.length()
	for it in 80:
		var rf := -f
		var rt := -t
		for k in n:
			rf += (pts[k][2] as Vector3) * p[k]
			rt += (pts[k][3] as Vector3) * p[k]
		for k in n:
			var g := (pts[k][2] as Vector3).dot(rf) + (pts[k][3] as Vector3).dot(rt) + eps * p[k]
			p[k] = maxf(p[k] - step * g, 0.0)
	return p


## The speed a part at p had at the blow's start (it keeps its way when its fastening goes).
func _was(i: int, rb: RigidBody3D, p: Vector3) -> Array:
	var mo: Array = _motion[i]
	var at := rb.global_transform.affine_inverse() * p
	return [_point_v(mo[0], mo[1], at), _spin_of(mo[0], mo[1])]


## How the bodies moved, from where they were tick by tick (their transforms), not the speeds Jolt
## reports: a car hanging on its coupler at the deck's end read 500 m/s at its truck for a tick while it
## turned at 1.6 rad/s (#1399's runs). A point `at` (the body's frame) between two samples:
static func _point_v(a: Array, b: Array, at: Vector3) -> Vector3:
	return ((b[1] as Transform3D) * at - (a[1] as Transform3D) * at) / maxf(float(b[0]) - float(a[0]), 1.0e-4)


## Its change of speed over the blow: the first two samples' against the last two's.
func _point_acc(i: int, at: Vector3) -> Vector3:
	var mo: Array = _motion[i]
	return (_point_v(mo[-2], mo[-1], at) - _point_v(mo[0], mo[1], at)) / _mid_span(mo)


static func _mid_span(mo: Array) -> float:
	return maxf((float(mo[-1][0]) + float(mo[-2][0])) * 0.5 - (float(mo[0][0]) + float(mo[1][0])) * 0.5, 1.0e-4)


## Its spin between two samples, rad/s (world).
static func _spin_of(a: Array, b: Array) -> Vector3:
	var d := ((b[1] as Transform3D).basis.orthonormalized() * (a[1] as Transform3D).basis.orthonormalized().inverse()).get_rotation_quaternion()
	var ang := d.get_angle()
	if ang < 1.0e-6:
		return Vector3.ZERO
	if ang > PI:
		ang -= TAU
	return d.get_axis().normalized() * ang / maxf(float(b[0]) - float(a[0]), 1.0e-4)


# --- The frame: a car of boards split at its sills' break -----------------------------------------

func _sills(i: int, rb: RigidBody3D) -> void:
	var car: Dictionary = w.train.sim.cars[w.bodies[i].car]
	var l: float = car.length
	var mid: float = (car.trucks.x + car.trucks.y) * 0.5
	# The contacts' forces along the car (u from its front), up and across it, in its own frame.
	var fu: Array[float] = []
	var fy: Array[float] = []
	var fx: Array[float] = []
	var inv := rb.global_basis.inverse()
	var xf_inv := rb.global_transform.affine_inverse()
	for c: Array in _forces(i, rb):
		var lp := xf_inv * (c[1] as Vector3)
		var lj := inv * (c[2] as Vector3)
		fu.append(clampf(lp.z + mid, 0.0, l))
		fy.append(lj.y)
		fx.append(lj.x)
	if fu.is_empty():
		return
	var m := rb.mass
	var z := 0.13 * 0.25 * 0.25 / 6.0 * 4.0
	var hold_v := tuning.sill_mor_mpa * 1.0e6 * z
	if car.kind in [&"coach", &"express", &"box"]:
		hold_v += tuning.body_truss_knm * 1000.0  # (its sides a truss over the sills)
	# Across, the side sills as a pair 2.4 m apart (the floor ties them).
	var hold_x := tuning.sill_mor_mpa * 1.0e6 * 0.13 * 0.25 * (tuning.car_width - 0.13)
	var worst := 0.0
	var at := l * 0.5
	for along_y in 2:
		var f: Array[float] = fy if along_y == 0 else fx
		var mm := _moments(fu, f, m, l)
		for k in mm.size():
			var u := l * (k + 1) / (mm.size() + 1)
			var moment: float = mm[k]
			var hold := hold_x
			if along_y == 0:
				# Sagging (its middle pushed down against its ends: the moment's sign up here) the truss
				# rods under it take their share.
				hold = hold_v + (tuning.truss_rods_kn * 1000.0 * 0.5 if moment > 0.0 else 0.0)
			var ratio := absf(moment) / hold
			if ratio > worst:
				worst = ratio
				at = u
	worst_bend[i] = maxf(float(worst_bend.get(i, 0.0)), snappedf(worst, 0.01))
	if worst >= 1.0:
		w.events.append({"t": w.time, "what": "sills broke", "car": int(w.bodies[i].car), "at_u": snappedf(at, 0.1),
			"of_hold": snappedf(worst, 0.01)})
		w._break_car(i, 0.0, "sills", clampf(at, 1.0, l - 1.0))


## The bending moment along a free beam (length l, mass m spread evenly) under point forces f at u:
## M(u) = sum over u_k < u of f_k (u - u_k), less the inertia the forces give it, (m / l) (a0 u^2 / 2 +
## alpha (u^3 / 6 - u_c u^2 / 2)), a0 and alpha its rigid acceleration and spin from the forces. At 23
## points along it (sagging positive: up at the ends, down in the middle).
static func _moments(u: Array[float], f: Array[float], m: float, l: float) -> Array[float]:
	var total := 0.0
	var about := 0.0
	var uc := l * 0.5
	for k in u.size():
		total += f[k]
		about += f[k] * (u[k] - uc)
	var a0 := total / m
	var alpha := about / (m * l * l / 12.0)
	var out: Array[float] = []
	for g in 23:
		var x := l * (g + 1) / 24.0
		var s := 0.0
		for k in u.size():
			if u[k] < x:
				s += f[k] * (x - u[k])
		s -= m / l * (a0 * x * x * 0.5 + alpha * (x * x * x / 6.0 - uc * x * x * 0.5))
		out.append(s)
	return out


# --- Trucks torn at the king bolt, wheels off their axles ------------------------------------------

func _trucks(i: int, rb: RigidBody3D) -> void:
	for c in rb.get_children():
		if not (c is Node3D) or not String(c.name).contains("Truck") or c.has_meta(&"torn"):
			continue
		var truck := c as Node3D
		var wheels := _truck_wheels(rb, truck)
		var p := truck.global_transform * Vector3(0.0, TrainModels.WHEEL_R + 0.3, 0.0)
		var f := _on_part(i, rb, tuning.truck_mass, p, wheels)
		var up := rb.global_basis.y
		var pull := maxf(f.dot(up), 0.0)
		var shear := (f - up * f.dot(up)).length()
		var load := pow(shear / (tuning.king_pin_shear_kn * 1000.0), 2.0) + pow(pull / (tuning.king_pin_pull_kn * 1000.0), 2.0)
		if load >= 1.0:
			truck.set_meta(&"torn", true)
			_queue.append({"i": i, "fn": _tear_truck, "truck": truck, "was": _was(i, rb, p), "kn": snappedf(f.length() / 1000.0, 1.0),
				"shear_kn": snappedf(shear / 1000.0, 1.0), "pull_kn": snappedf(pull / 1000.0, 1.0)})


## The wheel shapes under a truck (its car's, by where they are).
static func _truck_wheels(rb: RigidBody3D, truck: Node3D) -> Array:
	var out := []
	var tz := (rb.global_transform.affine_inverse() * truck.global_position).z
	for c in rb.get_children():
		if c is CollisionShape3D and c.has_meta(&"wheel") and absf((c as Node3D).position.z - tz) < TrainModels.WHEELBASE * 0.5 + 0.2:
			out.append(c)
	return out


func _tear_truck(q: Dictionary) -> void:
	var i: int = q.i
	var rb := w.body(i)
	var truck: Node3D = q.truck
	if not is_instance_valid(truck) or truck.get_parent() != rb:
		return
	var wheels := _truck_wheels(rb, truck)
	var which := 0 if (rb.global_transform.affine_inverse() * truck.global_position).z < 0.0 else 1
	var nb := _piece(i, rb, truck.global_transform, tuning.truck_mass, "Truck", "truck", q, "truck%d" % which)
	nb.center_of_mass = Vector3(0.0, TrainModels.WHEEL_R, 0.0)
	_less(rb, nb, tuning.truck_mass)
	truck.reparent(nb, true)
	for s: Node in wheels:
		s.reparent(nb, true)
	var frame := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(tuning.gauge + 0.6, 0.45, TrainModels.WHEELBASE + 0.4)
	frame.shape = box
	frame.position = Vector3(0.0, TrainModels.WHEEL_R + 0.25, 0.0)
	nb.add_child(frame)
	w.events.append({"t": w.time, "what": "torn off", "car": int(w.bodies[i].car), "part": "truck", "kn": q.kn,
		"shear_kn": q.shear_kn, "pull_kn": q.pull_kn, "v": snappedf((q.was[0] as Vector3).length(), 0.1),
		"body_v": snappedf(rb.linear_velocity.length(), 0.1)})


func _wheels(i: int, rb: RigidBody3D) -> void:
	for c in rb.get_children():
		if not (c is CollisionShape3D) or not c.has_meta(&"wheel") or c.has_meta(&"torn"):
			continue
		var s := c as CollisionShape3D
		var p := s.global_position
		var f := _on_part(i, rb, tuning.wheel_mass, p, [s], true)
		var along := absf(f.dot(rb.global_basis.x))
		if along >= tuning.wheel_press_kn * 1000.0:
			s.set_meta(&"torn", true)
			_queue.append({"i": i, "fn": _tear_wheel, "shape": s, "was": _was(i, rb, p), "kn": snappedf(along / 1000.0, 1.0)})


func _tear_wheel(q: Dictionary) -> void:
	var i: int = q.i
	var rb := w.body(i)
	var s: CollisionShape3D = q.shape
	if not is_instance_valid(s) or s.get_parent() != rb:
		return
	var side := signf((rb.global_transform.affine_inverse() * s.global_position).x)
	var lz := (rb.global_transform.affine_inverse() * s.global_position).z
	# Its wheelset in the truck's model: the nearer one, drawn without that wheel from now on.
	var set_xf := rb.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, TrainModels.WHEEL_R, lz))
	for t in rb.get_children():
		if t is Node3D and String(t.name).contains("Truck") and t.has_meta(&"wheels"):
			for ws: Node3D in t.get_meta(&"wheels"):
				if is_instance_valid(ws) and ws.global_position.distance_to(set_xf.origin) < 0.4:
					set_xf = ws.global_transform
					TrainModels.lose_wheel(tuning, ws, side)
	var nb := _piece(i, rb, set_xf, tuning.wheel_mass, "Wheel", "wheel", q, "w%d%d" % [0 if lz < 0.0 else 1, 0 if side < 0.0 else 1])
	w.bodies[-1]["side"] = side
	nb.center_of_mass = Vector3(side * (tuning.gauge * 0.5), 0.0, 0.0)
	_less(rb, nb, tuning.wheel_mass)
	s.reparent(nb, true)
	nb.add_child(TrainModels.lone_wheel(tuning, side))
	w.events.append({"t": w.time, "what": "torn off", "car": int(w.bodies[i].car), "part": "wheel", "kn": q.kn,
		"v": snappedf((q.was[0] as Vector3).length(), 0.1)})


# --- The engine: stack, dome, cab, boiler -----------------------------------------------------------

## The engine's parts: the shapes tagged `part` (TrainCars), the region of its model's triangles each
## takes (its frame: x, y, z from the frame's origin), what holds it and its mass.
func _engine_parts() -> Dictionary:
	return {
		"stack": {"hold": tuning.stack_hold_kn, "m": tuning.stack_mass, "box": region(&"stack")},
		"dome": {"hold": tuning.dome_hold_kn, "m": tuning.dome_mass, "box": region(&"dome")},
		"cab": {"hold": tuning.cab_hold_kn, "m": tuning.cab_mass, "box": region(&"cab")},
		"boiler": {"hold": tuning.boiler_hold_kn, "m": tuning.boiler_mass, "box": region(&"boiler")},
	}


func _engine(i: int, rb: RigidBody3D) -> void:
	var parts := _engine_parts()
	for part: String in ["stack", "dome", "cab", "boiler"]:
		var shapes := _shapes_of(rb, part)
		if shapes.is_empty():
			continue
		var d: Dictionary = parts[part]
		var m: float = d.m
		var p := _centre(rb, shapes)
		var carried: Array[String] = []
		if part == "boiler":
			# (its stack and dome go with it if they're still on; what it strikes is its own load)
			for o: String in ["stack", "dome"]:
				var more := _shapes_of(rb, o)
				if not more.is_empty():
					shapes.append_array(more)
					m += float(parts[o].m)
					carried.append(o)
			var crush := _contact_force(i, rb, _shapes_of(rb, "boiler")).length()
			if not split.has(i) and crush >= tuning.boiler_split_kn * 1000.0:
				split[i] = true
				rb.set_meta(&"boiler_split", true)
				w.events.append({"t": w.time, "what": "boiler split", "car": int(w.bodies[i].car), "kn": snappedf(crush / 1000.0, 1.0)})
		var f := _on_part(i, rb, m, p, shapes, part != "boiler")
		if f.length() >= float(d.hold) * 1000.0:
			for s: Node in shapes:
				s.set_meta(&"part_torn", true)
			_queue.append({"i": i, "fn": _tear_engine_part, "part": part, "shapes": shapes, "m": m, "was": _was(i, rb, p), "with": carried,
				"kn": snappedf(f.length() / 1000.0, 1.0)})
			return  # (one a tick)


func _shapes_of(rb: RigidBody3D, part: String) -> Array:
	var out := []
	for c in rb.get_children():
		if c is CollisionShape3D and StringName(c.get_meta(&"part", &"")) == StringName(part) and not c.has_meta(&"part_torn"):
			out.append(c)
	return out


static func _centre(rb: RigidBody3D, shapes: Array) -> Vector3:
	var c := Vector3.ZERO
	for s: Node3D in shapes:
		c += s.global_position
	return c / maxf(shapes.size(), 1) if not shapes.is_empty() else rb.global_position


func _tear_engine_part(q: Dictionary) -> void:
	var i: int = q.i
	var rb := w.body(i)
	var part: String = q.part
	var nb := _piece(i, rb, rb.global_transform, float(q.m), part.capitalize(), part, q)
	var c := Vector3.ZERO
	for s: Node3D in q.shapes:
		if is_instance_valid(s) and s.get_parent() == rb:
			c += s.position
			s.reparent(nb, true)
	nb.center_of_mass = c / maxf((q.shapes as Array).size(), 1)
	_less(rb, nb, float(q.m))
	var t0 := Time.get_ticks_usec()
	var regions: Array[AABB] = [_engine_parts()[part].box]
	w.bodies[-1]["with"] = q.with
	for o: String in q.with:
		regions.append(_engine_parts()[o].box)
	var model := cut_model(rb, regions)
	if model:
		nb.add_child(model)
		model.transform = Transform3D.IDENTITY
	w.events.append({"t": w.time, "what": "torn off", "car": int(w.bodies[i].car), "part": part, "kn": q.kn,
		"v": snappedf((q.was[0] as Vector3).length(), 0.1), "body_v": snappedf(rb.linear_velocity.length(), 0.1),
		"build_ms": snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.1)})


## The triangles of `rb`'s drawn model (its meshes) whose middles lie in any of `regions` (the body's
## frame), taken out into a model of their own (in the same frame): what a torn part takes with it.
static func cut_model(rb: Node3D, regions: Array[AABB]) -> Node3D:
	var out := Node3D.new()
	out.name = "Model"
	var inv := rb.global_transform.affine_inverse()
	for mi_n in rb.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var to_body := inv * mi.global_transform
		var keep := ArrayMesh.new()
		var take := ArrayMesh.new()
		for sidx in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(sidx)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.is_empty():
				idx.resize(verts.size())
				for k in verts.size():
					idx[k] = k
			var a := PackedInt32Array()
			var b := PackedInt32Array()
			for t in range(0, idx.size() - 2, 3):
				var mid := to_body * ((verts[idx[t]] + verts[idx[t + 1]] + verts[idx[t + 2]]) / 3.0)
				var inside := false
				for r in regions:
					if r.has_point(mid):
						inside = true
						break
				var dst := b if inside else a
				dst.append(idx[t])
				dst.append(idx[t + 1])
				dst.append(idx[t + 2])
			var mat := mi.get_surface_override_material(sidx) if mi.get_surface_override_material(sidx) else mi.mesh.surface_get_material(sidx)
			for pair in [[keep, a], [take, b]]:
				if (pair[1] as PackedInt32Array).is_empty():
					continue
				var na := arr.duplicate()
				na[Mesh.ARRAY_INDEX] = pair[1]
				(pair[0] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
				(pair[0] as ArrayMesh).surface_set_material((pair[0] as ArrayMesh).get_surface_count() - 1, mat)
		if take.get_surface_count() == 0:
			continue
		var piece := MeshInstance3D.new()
		piece.mesh = take
		piece.material_override = mi.material_override
		piece.transform = to_body
		out.add_child(piece)
		mi.mesh = keep
	return out if out.get_child_count() > 0 else null


# --- A part torn: a body of its own ----------------------------------------------------------------

func _piece(i: int, rb: RigidBody3D, at: Transform3D, m: float, nm: String, part: String, q: Dictionary, lost := "") -> RigidBody3D:
	var nb := w._body(w._host(), at, m, rb.physics_material_override, "%s%s" % [rb.name, nm])
	nb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	nb.set_meta(&"train_car", w.bodies[i].car)
	nb.set_meta(&"surface", &"metal" if part != "cab" else &"wood")
	nb.set_meta(&"wreck_part", part)
	nb.contact_monitor = true
	nb.max_contacts_reported = 16
	nb.linear_velocity = q.was[0]
	nb.angular_velocity = q.was[1]
	rb.mass = maxf(rb.mass - m, rb.mass * 0.3)
	nb.add_collision_exception_with(rb)
	rb.add_collision_exception_with(nb)
	_apart.append([nb, rb, w.time + APART_S])
	var n := w.bodies.size()
	nb.set_meta(&"wreck_i", n)
	w.bodies.append({"body": nb, "car": w.bodies[i].car, "kind": w.bodies[i].kind, "part": part, "of": i,
		"torn_at": rb.global_position, "t": w.time})
	((w.bodies[i] as Dictionary).get_or_add("lost", []) as Array).append(lost if lost != "" else part)
	RubbleSleep.let_go(rb)
	return nb


## What a part took with it moves its body's centre of mass: (M c - m c_p) / (M - m), in the body's frame
## (an engine's frame without its 11 t boiler balances as a frame, low and back over its drivers).
static func _less(rb: RigidBody3D, nb: RigidBody3D, m: float) -> void:
	if rb.center_of_mass_mode != RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM:
		return
	var whole := rb.mass + m
	var cp := rb.global_transform.affine_inverse() * (nb.global_transform * nb.center_of_mass)
	rb.center_of_mass = (rb.center_of_mass * whole - cp * m) / maxf(rb.mass, 1.0)


# --- A save laid again (TrainWreck.restore) --------------------------------------------------------

## A whole body's parts torn off before the save: gone from it again (their shapes, their triangles,
## a truck and its wheels), its mass less theirs.
static func restore_lost(rb: RigidBody3D, b: Dictionary, t: Train) -> void:
	var lost: Array = b.get("lost", [])
	if lost.is_empty():
		return
	var tu := t.tuning
	var regions: Array[AABB] = []
	for what: String in lost:
		if what in ["stack", "dome", "cab", "boiler"]:
			regions.append(region(StringName(what)))
			rb.mass -= float(tu.get(what + "_mass"))
			for c in rb.get_children():
				var p := StringName(c.get_meta(&"part", &""))
				if c is CollisionShape3D and (p == StringName(what) or (what == "boiler" and p in [&"stack", &"dome"])):
					c.free()
		elif what.begins_with("truck"):
			rb.mass -= tu.truck_mass
			for c in rb.get_children():
				if c is Node3D and String(c.name).contains("Truck") and (int(what.right(1)) == 0) == ((c as Node3D).position.z < 0.0):
					for s: Node in _truck_wheels(rb, c as Node3D):
						s.free()
					c.free()
					break
	if not regions.is_empty():
		var cut := cut_model(rb, regions)
		if cut:
			cut.free()


## A part torn off before the save, built again where it lay: its shapes, its model, its mass.
static func restore_piece(rb: RigidBody3D, b: Dictionary, t: Train) -> void:
	var tu := t.tuning
	var part := String(b.part)
	var car: Dictionary = t.sim.cars[int(b.car)]
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	match part:
		"truck":
			rb.mass = tu.truck_mass
			var truck := TrainModels.truck(tu)
			rb.add_child(truck)
			for z in [-TrainModels.WHEELBASE * 0.5, TrainModels.WHEELBASE * 0.5]:
				for side in [-1.0, 1.0]:
					if "w%d%d" % [0 if z < 0.0 else 1, 0 if side < 0.0 else 1] in b.get("lost", []):
						for ws: Node3D in truck.get_meta(&"wheels"):
							if signf(ws.position.z) == signf(z):
								TrainModels.lose_wheel(tu, ws, side)
						continue
					rb.add_child(_wheel_shape(tu, side, z))
			var frame := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(tu.gauge + 0.6, 0.45, TrainModels.WHEELBASE + 0.4)
			frame.shape = box
			frame.position = Vector3(0.0, TrainModels.WHEEL_R + 0.25, 0.0)
			rb.add_child(frame)
			rb.center_of_mass = Vector3(0.0, TrainModels.WHEEL_R, 0.0)
		"wheel":
			var side := float(b.get("side", 1.0))
			rb.mass = tu.wheel_mass
			rb.add_child(_wheel_shape(tu, side, 0.0, 0.0))
			rb.add_child(TrainModels.lone_wheel(tu, side))
			rb.center_of_mass = Vector3(side * tu.gauge * 0.5, 0.0, 0.0)
		_:
			# The engine's: its shapes from the car's list, its triangles cut from a model of it.
			var want: Array[StringName] = [StringName(part)]
			for o: String in b.get("with", []):
				want.append(StringName(o))
			var m := 0.0
			var regions: Array[AABB] = []
			for o: StringName in want:
				m += float(tu.get(String(o) + "_mass"))
				regions.append(region(o))
			rb.mass = m
			var c := Vector3.ZERO
			var n := 0
			for sh: Dictionary in TrainCars.shapes(car, tu):
				if StringName(sh.get("part", &"")) in want:
					t.view._solid_shape_into(rb, sh)
					c += sh.at
					n += 1
			rb.center_of_mass = c / maxf(n, 1)
			var whole := TrainModels.car(car, tu)
			rb.add_child(whole)
			if part == "boiler":
				for o: StringName in [&"stack", &"dome"]:
					if not o in want:
						var gone := cut_model(rb, [region(o)] as Array[AABB])
						if gone:
							gone.free()
			var taken := cut_model(rb, regions)
			whole.free()
			if taken:
				rb.add_child(taken)


## The region of the engine's model a part takes (its frame: x across, y up, z back from the trucks' middle).
static func region(part: StringName) -> AABB:
	match part:
		&"stack": return AABB(Vector3(-0.7, 2.42, -2.7), Vector3(1.4, 2.0, 1.4))
		&"dome": return AABB(Vector3(-0.6, 2.42, -0.6), Vector3(1.2, 1.2, 1.4))
		&"cab": return AABB(Vector3(-1.4, 1.2, 2.45), Vector3(2.8, 2.6, 3.0))
		&"boiler": return AABB(Vector3(-0.9, 1.08, -3.4), Vector3(1.8, 3.5, 5.85))
	return AABB()


static func _wheel_shape(tu: TrainTuning, side: float, z: float, y := TrainModels.WHEEL_R) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = TrainModels.WHEEL_R
	c.height = 0.12
	cs.shape = c
	cs.rotation_degrees = Vector3(0, 0, 90)
	cs.position = Vector3(side * (tu.gauge * 0.5 - 0.02), y, z)
	cs.set_meta(&"wheel", true)
	return cs
