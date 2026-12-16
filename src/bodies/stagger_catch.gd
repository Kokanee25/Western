extends RefCounted
## One free hand during a shove. Only the live stagger owns this object.
## World queries run on the main thread, never in a pose worker.

const LOOK_AHEAD := 0.078
const DEADLINE := 0.49
const RELEASE := 0.32
const PALM_TOLERANCE := 0.012
const BRAKE := 3.8 # m/s² of additional deceleration at full load

var side := ""
var member: StructureMember
var surface := Vector3.ZERO
var normal := Vector3.UP
var _anchor := Vector3.ZERO
var _axis := Vector3.UP
var _origin := Vector3.ZERO
var _ankles := {}
var _stance_y := 0.0
var _step := Vector3.ZERO
var _compression := 0.0
var _force := 0.0
var _recoil_clip: MotionClip
var _backward := 0.0
var _depth := 0.0
var _reaction := 0.0
var _flight := 0.0
var _peak := 0.0
var _impact := 0.0
var _follow := 0.0
var _settled := false
var _required := false
var _vertical := false
var _age := 0.0
var _held := 0.0
var _leaving := 0.0
var _release_weight := 0.0
var _load := 0.0
var weight := 0.0
var contact := false
var failed := false
var gap := INF
var grip := 0.0
var _rail := Vector3.ZERO
var _error := 0.0
var _correction := 0.0
var _deadline := DEADLINE
var _release_time := RELEASE
var _step_end := 0.414
var _planted := false
var _landing := Vector3.ZERO
var _gather_end := 0.0
var _min_hold := 0.0


func _solid(m: StructureMember) -> bool:
	if not is_instance_valid(m) or not m.is_inside_tree() or m.broken or not (m.collision_layer & Layers.WORLD):
		return false
	var kit := m.get_parent() as KitProp
	return kit == null or (not kit.loose and kit.definition.get("fixture", false))


func _ray(man: HumanBody, a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, Layers.WORLD)
	if is_instance_valid(man._blocker):
		q.exclude = [man._blocker.get_rid()]
	Prof.count(&"q_walk")
	return World.space(man).intersect_ray(q)


func _try(man: HumanBody, hand: String, from: Vector3, to: Vector3, post: bool) -> bool:
	var hit := _ray(man, from, to)
	var m := hit.get("collider") as StructureMember
	if not _solid(m):
		return false
	var n: Vector3 = hit.normal
	if post:
		if m.kind not in [&"post", &"stud"] or absf(n.y) > 0.15 or n.dot((from - to).normalized()) < 0.8:
			return false
	elif n.y < 0.94 or (m.kind != &"furniture_top" and not (m.kind == &"trim" and
			(m.get_meta(&"draw", {}) as Dictionary).get("profile", "") == "handrail")):
		return false
	var shoulder := (man.pivots["upper_arm_" + hand] as Node3D).global_position
	var at: Vector3 = hit.position
	var cross_rail := Vector3.ZERO
	if m.kind == &"trim":
		# Railing.build runs the cap along local X. Aim for its crown even
		# when the broad-phase ray clipped only the edge of the cap.
		var across := m.global_basis.z.normalized()
		var outward := man.global_basis.x * (-1.0 if hand == "l" else 1.0)
		cross_rail = across if across.dot(outward) >= 0.0 else -across
		at -= cross_rail * cross_rail.dot(at - m.global_position)
	var palm := at + n * man.GRAB_OFF_SKIN
	# Allow for the step and knee bend. A broad-phase hit never counts as a hold.
	if shoulder.distance_to(palm) > man._arm_length(hand) + 0.22 or not _ray(man, shoulder, palm).is_empty():
		return false
	_rail = cross_rail
	_origin = man.global_position
	if man._lib != null and _backward > 0.0:
		_recoil_clip = LibraryMotion.clip(&"brace_recoil")
	_stance_y = man._rig.position.y
	for foot: String in ["l", "r"]:
		_ankles[foot] = (man.pivots["foot_" + foot] as Node3D).global_transform
	side = hand
	member = m
	surface = at
	normal = n
	_anchor = m.to_local(at)
	_axis = m.global_basis.inverse() * n
	_vertical = post
	# The shove moves him first. The reaching hand has a reaction latency and
	# then its own travel time. Narrow rails and vertical faces need more aim.
	var precise := post or m.kind == &"trim"
	var distance := man.palm(hand).distance_to(palm)
	_reaction = clampf(0.173 - 0.024 * _force + (0.024 if precise else 0.0), 0.12, 0.19)
	_flight = clampf(0.082 + 0.21 * distance, 0.15, 0.235)
	if m.kind == &"trim":
		# A quick startle, then enough time to carry the hand over the cap.
		# Keep the shove velocity and the ragdoll on the normal physics clock.
		_flight = clampf(0.216 + 0.25 * distance, 0.286, 0.368)
		_deadline = _reaction + _flight + 0.079
		_release_time = 0.51
		_step_end = _reaction + _flight + 0.06
		# First sweep follows the shoulder. The committed reach is less
		# accurate on a hard shove. A broad cap can still catch the palm.
		# Limit idle sway so it cannot turn an easy grab into a miss.
		var span := man._arm_length(hand) * lerpf(0.77, 0.935, _force / 1.22)
		var outward := man.global_basis.x * (-1.0 if hand == "l" else 1.0)
		var sway := clampf((shoulder - _origin).dot(outward) - 0.20, -0.005, 0.005)
		var predicted := _origin + outward * (span + sway)
		_error = _rail.dot(predicted - at) * smoothstep(0.70, 1.08, _force)
		if absf(_error) <= m.size.z * 0.5:
			_error = 0.0
		else:
			_correction = absf(_error) / 0.385
			_deadline = _reaction + _flight + 0.263
	return true


func find(man: HumanBody, dir: Vector3, speed: float, limit: float) -> bool:
	_required = speed > limit
	_backward = smoothstep(0.38, 0.92, man.global_basis.z.dot(dir))
	_force = clampf(speed / maxf(limit, 0.1), 0.55, 1.22)
	_step = dir * maxf(0.0, speed * 0.44 - 0.071)
	var base := man.global_position
	for hand: String in ["l", "r"]:
		if man.hand_busy(hand) or not man._hand_free(hand):
			continue
		var across := man.global_basis.x * (-1.0 if hand == "l" else 1.0)
		for width: float in [0.53, 0.44, 0.65]:
			var p := base + across * width + dir * (speed * LOOK_AHEAD)
			if _try(man, hand, p + Vector3.UP * 1.23, p + Vector3.UP * 0.70, false):
				return true
		var low := base + across * 0.50 + Vector3.UP * 0.90
		if _try(man, hand, low, low + dir * 0.46, true):
			return true
	return false


func _lose() -> void:
	if _required:
		failed = true
	contact = false
	_release_weight = weight
	_leaving = 0.001


func advance(man: HumanBody, dt: float, speed: float) -> float:
	_age += dt
	if _leaving == 0.0:
		if not is_instance_valid(member) or not _solid(member) or man.hand_busy(side) or not man._hand_free(side) or not man.physiology.can_stand():
			_lose()
		elif member.to_global(_anchor).distance_to(surface) > 0.025 or (member.global_basis * _axis).dot(normal) < 0.99:
			_lose()
		elif not contact and _age > _deadline:
			_lose()
		elif contact:
			if _held == 0.0:
				# Only the velocity left at contact loads the arm. A lower top
				# has already taken some of the available knee travel.
				var low_top := clampf(1.0 - surface.y + _origin.y, 0.0, 0.25)
				_impact = clampf(speed / maxf(man.catch_speed(), 0.1), 0.0, 1.2)
				_peak = 0.094 + 0.061 * _impact + 0.115 * low_top + (0.029 if _vertical else 0.0)
				_follow = 0.155 + 0.32 * man.global_position.distance_to(_origin)
				if _rail != Vector3.ZERO:
					# Even after the feet slow his travel his knees still have
					# to absorb the drop. Let the torso rise after the foot lands.
					_impact = maxf(_impact, 0.55 * smoothstep(0.54, 1.12, _force))
					_peak = 0.147 + 0.075 * _impact + 0.115 * low_top
					_follow += 0.105
					_gather_end = _peak + 0.58 if _correction > 0.0 else 0.0
					_min_hold = 0.54 + 0.32 * _force + 0.68 * _correction
			_held += dt
			_load = smoothstep(0.0, 0.10, _held)
			speed = maxf(0.0, speed - BRAKE * _load * dt)
			if _held >= 0.12 and speed <= man.catch_speed() * 0.65:
				_required = false
			var ready := _settled and _held > maxf(_peak, _min_hold) and _compression < 0.145
			if speed <= man.STAGGER_DONE and (ready or _held > maxf(1.1, _min_hold + 0.36)):
				_lose()
	if _leaving > 0.0:
		_leaving += dt
		weight = _release_weight * (1.0 - smoothstep(0.0, _release_time, _leaving))
	else:
		weight = smoothstep(_reaction, _reaction + _flight, _age)
	grip = smoothstep(0.0, 0.166, _held) * (1.0 - smoothstep(0.0, 0.115, _leaving)) if _rail != Vector3.ZERO else 0.0
	# Initial recoil, then an asymmetric dip after actual palm contact. The elbow
	# straightens as the hips drive upward, before the hand peels away.
	var low := clampf(1.0 - (surface.y - man.global_position.y), 0.0, 0.25)
	# Critically damped response to the impact. At one time constant he
	# bottoms out. Let the shoulder load then decay into the push-off.
	var phase := _held / maxf(_peak, 0.01)
	if _rail != Vector3.ZERO:
		# Round off the landing into a deeper, slower push through the palm.
		if phase < 1.0:
			phase *= 0.39 + 0.61 * phase
		else:
			phase = 1.0 + (phase - 1.0) * 0.79
	var response := phase * exp(1.0 - phase)
	_compression = response * _impact * weight
	var rise := 1.0 - response if phase > 1.0 else 0.0
	var returning := 1.0 - smoothstep(0.0, _release_time, _leaving)
	var sink := smoothstep(0.052, _reaction + _flight, _age) * returning
	_depth = (0.044 + low * 0.48) * sink + (0.168 - 0.18 * low) * _compression
	if _rail != Vector3.ZERO:
		# Transfer weight to the boots before peeling the hand away.
		_depth -= 0.039 * rise * returning
	var towards := 1.0 if side == "l" else -1.0
	var recoil := smoothstep(0.0, 0.135, _age) * (1.0 - smoothstep(0.135, _reaction + _flight + 0.025, _age))
	if _rail != Vector3.ZERO:
		recoil = 0.76 * smoothstep(0.0, 0.198, _age) * (1.0 - smoothstep(0.198, _reaction + _flight, _age))
	var carry := smoothstep(0.103, _reaction + _flight, _age) * (1.0 - rise * 0.47) * returning
	var lean: Dictionary = man._stumble_lean
	lean[&"abdomen"] = lean.abdomen * recoil + Vector3(-5.0 * carry - 9.0 * _compression,
			6.0 * towards * carry, towards * (7.5 * carry + 8.0 * _compression))
	lean[&"chest"] = lean.chest * recoil + Vector3(-5.0 * _compression,
			5.0 * towards * carry, towards * (4.0 * carry + 4.0 * _compression))
	# Look down before the palm arrives. Bring the head back up while
	# the elbow still carries some weight. Keep an occupied arm untouched.
	var glance := smoothstep(0.085, 0.275, _age) * (1.0 - smoothstep(0.075, 0.425, _held)) * returning
	var nod := smoothstep(0.03, _peak + 0.076, _held) * (1.0 - smoothstep(_peak + 0.08, _peak + 0.33, _held))
	if _rail != Vector3.ZERO:
		glance = smoothstep(0.13, 0.39, _age) * (1.0 - smoothstep(_peak, _peak + 0.59, _held)) * returning
		nod = smoothstep(0.06, _peak + 0.115, _held) * (1.0 - smoothstep(_peak + 0.115, _peak + 0.51, _held))
	lean[&"neck"] = Vector3(-13.0 * glance - 5.0 * nod * returning + 5.0 * rise * weight,
			towards * 19.0 * glance, -9.0 * towards * carry)
	var other := "r" if side == "l" else "l"
	var free := not man.hand_busy(other) and man._hand_free(other)
	var swing := smoothstep(0.095, 0.33, _age) * (1.0 - smoothstep(0.05, _peak + 0.30, _held))
	swing *= returning * clampf(_force, 0.0, 1.12) if free else 0.0
	var bend := smoothstep(0.15, 0.38, _age) * (1.0 - smoothstep(0.18, _peak + 0.53, _held))
	bend *= returning if free else 0.0
	if free and _rail != Vector3.ZERO:
		# The elbow trails the shoulder and stays loose until the step settles.
		swing = smoothstep(0.114, 0.422, _age) * (1.0 - smoothstep(0.10, _peak + 0.54, _held))
		swing *= returning * clampf(_force, 0.0, 1.0)
		bend = smoothstep(0.18, 0.52, _age) * (1.0 - smoothstep(_peak, _peak + 0.79, _held)) * returning
	lean["upper_arm_" + other] = Vector3(25.0, -11.0 * towards, 39.0 * towards) * swing
	lean["forearm_" + other] = Vector3(37.0, 0.0, -7.0 * towards) * bend
	if _recoil_clip != null:
		lean.erase("hand_" + other)
		_blend_recoil(lean, other, free, returning)
	return speed


# CMU 104_13, relative to the start of its recoil. The capture is for a free
# right arm. Reflect rotations across his midline for a free left arm.
# The root, legs and reaching arm always belong to the live contact solver.
func _blend_recoil(lean: Dictionary, other: String, free: bool, returning: float) -> void:
	var t := _age * lerpf(0.88, 1.07, smoothstep(0.55, 1.22, _force))
	if _rail != Vector3.ZERO:
		t *= 0.76
	var k := _backward * returning * smoothstep(0.02, 0.13, t) * (1.0 - smoothstep(0.58, 0.96, t))
	k *= smoothstep(0.40, 1.18, _force)
	if k <= 0.0:
		return
	var sample := _recoil_clip.sample(t)
	var torso := _mirrored(sample.chest, other)
	var neck := _mirrored(sample.neck, other)
	# Keep his gaze and lean over the supporting palm after it takes weight.
	var trunk := k * lerpf(0.34, 0.13, weight)
	_add_turn(lean, &"abdomen", torso, trunk * 0.43)
	_add_turn(lean, &"chest", torso, trunk * 0.57)
	_add_turn(lean, &"neck", neck, k * 0.33)
	if free:
		_mix_arm(lean, "upper_arm_" + other, _mirrored(sample.upper_arm_r, other), 0.58 * k)
		_mix_arm(lean, "forearm_" + other, _mirrored(sample.forearm_r, other), 0.63 * k)
		_add_turn(lean, "hand_" + other, _mirrored(sample.hand_r, other), k * 0.28)


func _mirrored(q: Quaternion, other: String) -> Quaternion:
	return q if other == "r" else Quaternion(q.x, -q.y, -q.z, q.w)


func _add_turn(lean: Dictionary, joint: StringName, q: Quaternion, amount: float) -> void:
	var base := Quaternion.from_euler((lean.get(joint, Vector3.ZERO) as Vector3) * (PI / 180.0))
	lean[joint] = (Quaternion.IDENTITY.slerp(q, amount) * base).get_euler() * (180.0 / PI)


func _mix_arm(lean: Dictionary, joint: StringName, q: Quaternion, amount: float) -> void:
	var base := Quaternion.from_euler((lean[joint] as Vector3) * (PI / 180.0))
	lean[joint] = base.slerp(q, amount).get_euler() * (180.0 / PI)


# Lock one boot while the other steps. Solve from this body's actual segment lengths.
func _plant(man: HumanBody, leg: String, mix: float) -> void:
	var foot := man.pivots["foot_" + leg] as Node3D
	var start: Transform3D = _ankles[leg]
	var travelled := man.global_position - _origin
	var target := start.origin + Vector3.UP * travelled.y
	var lead := leg == side
	var phase := smoothstep(0.084, _step_end, _age) if lead else smoothstep(_peak, _peak + maxf(0.01, _follow), _held)
	var stride := travelled.slide(Vector3.UP)
	if lead:
		stride = _step.lerp(stride, smoothstep(0.24, _step_end if _rail != Vector3.ZERO else 0.43, _age))
		if _rail != Vector3.ZERO:
			# Once the boot lands the pelvis can still travel past it.
			if not _planted and phase >= 1.0:
				_planted = true
				_landing = stride
			if _planted:
				stride = _landing
	elif _correction > 0.0:
		# Get the unloaded foot moving as the hand changes course. Spread
		# his stance briefly and bring it back in after transferring weight.
		var recover := _reaction + _flight + 0.04
		phase = smoothstep(recover, recover + 0.36, _age)
		var gather := smoothstep(_peak + 0.18, _peak + 0.58, _held)
		var spread := minf(absf(_error) * 1.35, 0.14)
		target -= _rail * spread * phase * (1.0 - gather)
		target.y += 0.037 * sin(PI * gather)
	target += stride * phase + Vector3.UP * (0.073 if lead else 0.052) * sin(PI * phase)
	solve_leg(man, leg, target, start.basis, mix)
	if not lead:
		_settled = (_correction == 0.0 or (_held > 0.0 and _held >= _gather_end)) and phase >= 0.999 and foot.global_position.distance_to(target) < 0.025


static func solve_leg(man: HumanBody, leg: String, target: Vector3, basis: Basis, mix: float) -> void:
	var hip := man.pivots["thigh_" + leg] as Node3D
	var knee := man.pivots["shin_" + leg] as Node3D
	var foot := man.pivots["foot_" + leg] as Node3D
	var upper := knee.global_position - hip.global_position
	var lower := foot.global_position - knee.global_position
	var axis := (target - hip.global_position).normalized()
	var d := clampf(hip.global_position.distance_to(target), 0.05, upper.length() + lower.length() - 0.001)
	var along := (upper.length_squared() - lower.length_squared() + d * d) / (2.0 * d)
	var forward := man.global_basis * Vector3(-0.26 if leg == "l" else 0.26, 0.0, -1.0)
	var thigh := axis * along + forward.slide(axis).normalized() * sqrt(maxf(0.0, upper.length_squared() - along * along))
	var shin := axis * d - thigh
	var h := hip.global_basis
	var k := knee.global_basis
	var f := foot.global_basis
	hip.global_basis = h.slerp(Basis(Quaternion(upper.normalized(), thigh.normalized())) * h, mix)
	knee.global_basis = k.slerp(Basis(Quaternion(lower.normalized(), shin.normalized())) * k, mix)
	foot.global_basis = f.slerp(basis, mix)


func done() -> bool:
	return _leaving >= _release_time


func apply(man: HumanBody) -> void:
	var mix := 1.0 - smoothstep(0.11, _release_time, _leaving)
	man._rig.position.y = lerpf(man._rig.position.y, _stance_y - _depth, mix)
	_plant(man, "l", mix)
	_plant(man, "r", mix)
	if weight <= 0.0 or not is_instance_valid(member) or not _solid(member) or man.hand_busy(side) or not man._hand_free(side):
		return
	var sx := -1.0 if side == "l" else 1.0
	var pole := man.global_basis * Vector3(0.34 * sx, 0.035 + 0.16 * _compression, 1.0)
	var along := man.global_basis * Vector3(sx * 0.82, 0.0, -0.57)
	# Lift clear of the lip before withdrawing the elbow toward the body.
	var arc := sin(PI * weight)
	var aim := surface + normal * (0.29 * arc) - man.global_basis.x * (sx * 0.12 * arc)
	if _rail != Vector3.ZERO:
		aim = surface + normal * (0.198 * arc) - _rail * (0.12 * arc)
		# Keep the forearm inside the cap. Turn the fingers across the
		# far edge with a little freedom along the span for the wrist.
		pole = man.global_basis * Vector3(-0.42 * sx, 0.075 + 0.19 * _compression, 1.0)
		along = (_rail - man.global_basis.z.slide(_rail) * 0.44).normalized()
		if _correction > 0.0:
			var back := smoothstep(0.0, _correction, _age - _reaction - _flight)
			# Clear the lip on the outward pass. Slide back across it, then
			# close the hand. Until it seats, the rail cannot brake the body.
			aim += (_rail * _error + normal * 0.042) * (1.0 - back)
	if _vertical:
		pole = man.global_basis * Vector3(0.76 * sx, -0.28, -0.65)
		along = Vector3.DOWN
		aim = surface + normal * (0.10 * arc)
	var solved := man._arm_to(side, aim, normal, weight, &"", pole, along)
	gap = man.palm(side).distance_to(surface + normal * man.GRAB_OFF_SKIN)
	if _leaving > 0.0:
		return
	var seated := _age >= _reaction + _flight + _correction or _correction == 0.0
	if seated and solved and weight >= 0.999 and gap <= PALM_TOLERANCE:
		contact = true
	elif contact:
		_lose()
