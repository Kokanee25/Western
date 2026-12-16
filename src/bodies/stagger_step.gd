extends RefCounted
## A backward recovery in open space. HumanBody owns collision, travel and falls.
## The captured ankles tell us WHEN to move. The live stance sets the distance.

const Catch = preload("res://src/bodies/stagger_catch.gd")
const END := 1.45
var lead := "l"
var upper_recovery := true  ## Switch off in the lab for the 08B control.
var elapsed := 0.0
var _clip: MotionClip
var _pose := {}
var _clock := 0.0
var _strength := 0.0
var _origin := Vector3.ZERO
var _base_y := 0.0
var _starts := {}
var _first := Vector3.ZERO
var _grounded := false
var _pitch := 0.0
var _pitch_speed := 0.0
var _turn := 0.0
var _turn_speed := 0.0
var _depth := 0.0
var _gain := 0.0
var _bias := 0.0
var _lag := 0.0
var _shift := Vector3.ZERO
var _rest := Transform3D.IDENTITY
var _release := 0.0
var _source := Vector3.ZERO
var _after := 0.0
var _second := Vector3.ZERO
var _targets := [Transform3D.IDENTITY, Transform3D.IDENTITY]


func start(man: HumanBody, point: Vector3, speed: float, limit: float) -> void:
	_origin = man.global_position
	# Approximate the source from the shove. No dependency on a live partner.
	_source = point - (man._stumble.dir as Vector3) * 0.65
	_source.y = (man.parts.head as Node3D).global_position.y
	_base_y = man._rig.position.y
	var offset := man.to_local(point)
	_strength = clampf(speed / limit, 0.0, 1.0)
	for side: String in ["l", "r"]:
		_starts[side] = (man.pivots["foot_" + side] as Node3D).global_transform
	# A central shove frees whichever boot is already behind.
	var split := ((_starts.l as Transform3D).origin - (_starts.r as Transform3D).origin).dot(man.global_basis.z)
	if offset.x > 0.025 or (absf(offset.x) <= 0.025 and split < 0.0):
		lead = "r"
	# A glancing shove rotates the near shoulder farther. The other arm
	# starts later as the weight goes onto the remaining support foot.
	_bias = smoothstep(0.0, 0.145, absf(offset.x))
	_lag = 0.075 + 0.065 * _bias
	_pitch_speed = 310.0 * _strength * clampf((offset.y - 0.78) / 0.50, 0.4, 1.1)
	_turn_speed = -clampf(offset.x / 0.16, -1.0, 1.0) * 240.0 * _strength
	if man._lib != null:
		_clip = LibraryMotion.clip(&"back_step")


func _turn_at(key: String, amount: float) -> Vector3:
	if _pose.is_empty():
		return Vector3.ZERO
	var q: Quaternion = _pose[key]
	if lead == "r":
		q = Quaternion(q.x, -q.y, -q.z, q.w)
	return Quaternion.IDENTITY.slerp(q, amount * _gain).get_euler() * (180.0 / PI)


func _event(key: String, fallback: float) -> float:
	return float(_clip.events.get(key, fallback)) if _clip != null else fallback


func advance(man: HumanBody, dt: float, speed: float) -> void:
	elapsed += dt
	_clock = maxf(0.0, elapsed - 0.038) * lerpf(1.45, 1.88, _strength)
	# Keep the catch quick but allow time to transfer weight before the next plant.
	var land := _event("lead_land", 0.73)
	if _clock > land:
		_clock = land + (_clock - land) * 0.78
	_pose = _clip.sample(_clock) if _clip != null else {}
	_gain = _strength * smoothstep(0.035, 0.18, elapsed) * (1.0 - smoothstep(0.68, 1.24, elapsed))
	var load := smoothstep(land - 0.17, land + 0.16, _clock) * (1.0 - smoothstep(land + 0.16, land + 0.66, _clock))
	var trail := _event("follow_land", 1.38)
	var settle := smoothstep(trail - 0.12, trail + 0.14, _clock) * (1.0 - smoothstep(trail + 0.14, 2.07, _clock))
	# Shove adds angular velocity at chest height. The trunk swings back
	# through neutral as the first heel catches the remaining travel.
	var goal := -(24.0 * load + 6.0 * settle) * _strength
	var left := dt
	while left > 0.0:
		var h := minf(left, 1.0 / 120.0)
		_pitch_speed += ((goal - _pitch) * 104.0 - _pitch_speed * 13.0) * h
		_turn_speed += (-_turn * 62.0 - _turn_speed * 9.0) * h
		_pitch += _pitch_speed * h
		_turn += _turn_speed * h
		left -= h
	var fade := 1.0 - smoothstep(1.03, END, elapsed)
	var lean: Dictionary = man._stumble_lean
	var sign_side := -1.0 if lead == "l" else 1.0
	# Unload the stepping boot, cross onto it, then let the hips recoil.
	# A delayed counter-turn keeps the shoulders from travelling with the belt.
	var brace := smoothstep(0.00, 0.18, elapsed)
	var cross_over := smoothstep(land - 0.43, land + 0.29, _clock)
	var return_over := smoothstep(trail - 0.29, trail + 0.28, _clock)
	var tail := 1.0 - smoothstep(0.95, END, elapsed)
	var lateral := -0.037 * brace + 0.121 * cross_over - 0.095 * return_over
	_shift = Vector3(sign_side * lateral, 0.0, 0.041 * load - 0.019 * settle) * _strength * tail
	var roll := sign_side * (6.0 * brace - 13.0 * cross_over + 9.0 * return_over) * _strength * tail
	var pitch := _pitch * fade
	var flinch := smoothstep(0.018, 0.125, elapsed) * (1.0 - smoothstep(0.125, 0.34, elapsed)) * _strength
	var check_back := smoothstep(0.36, 0.64, elapsed) * (1.0 - smoothstep(0.96, END, elapsed)) * _strength
	var twist := -sign_side * ((5.0 + 9.0 * _bias) * flinch + 10.0 * _strength * load - 4.0 * _strength * settle)
	var belt := -sign_side * (9.0 * cross_over - 6.0 * return_over) * _strength * tail
	lean[&"pelvis"] = _turn_at("pelvis", 0.42) + Vector3(0.0, belt, -0.39 * roll)
	lean[&"abdomen"] = Vector3(0.43 * pitch, _turn * 0.36 * fade - 0.65 * belt, roll * 0.82)
	lean[&"chest"] = _turn_at("chest", 0.64) + Vector3(0.57 * pitch - 2.5 * flinch - 4.0 * check_back,
			_turn * 0.64 * fade + twist, 0.57 * roll + sign_side * 4.0 * flinch)
	lean[&"neck"] = _turn_at("neck", 0.20) + Vector3(-0.54 * pitch - 5.0 * load - 8.0 * flinch + 6.0 * check_back,
			-_turn * fade - 0.80 * twist - 0.35 * belt - 3.0 * sign_side * check_back, -roll * 0.6 - 3.0 * sign_side * flinch)
	if upper_recovery:
		# The belt changes direction before the shoulders. Keep the chest turned
		# a little longer, then let the far shoulder lead the return.
		var brace_turn := smoothstep(land - 0.19, land + 0.21, _clock)
		var unwind := smoothstep(trail - 0.08, trail + 0.42, _clock)
		var follow := (brace_turn - unwind) * _strength * tail
		lean[&"abdomen"] += Vector3(4.0, -2.5 * sign_side, 2.0 * sign_side) * follow
		lean[&"chest"] += Vector3(-5.5, 11.0 * sign_side, -6.0 * sign_side) * follow
	_arm(man, lead, true)
	_arm(man, "r" if lead == "l" else "l", false)
	# Two separate impulses into the knees, with a visible rise between them.
	var crouch := smoothstep(0.02, 0.27, elapsed) * (1.0 - smoothstep(0.76, 1.28, elapsed))
	_depth = _strength * (0.055 * crouch + 0.078 * load + 0.038 * settle)
	_depth += 0.022 * check_back + 0.024 * smoothstep(0.42, 0.79, elapsed)
	if not _grounded:
		var travel := (man.global_position - _origin).slide(Vector3.UP)
		var dir: Vector3 = man._stumble.dir
		var predicted := speed * speed / (2.0 * man.STAGGER_BRAKE)
		var extra := minf(0.164 * _strength, (travel.length() + predicted) * 0.55)
		_first = travel + dir * (predicted + extra) + man.global_basis.x * (sign_side * 0.33 * extra)
		_grounded = _clock >= land
	if _clock < trail:
		_second = (man.global_position - _origin).slide(Vector3.UP) - man.global_basis.x * sign_side * 0.016 * _strength


func _arm(man: HumanBody, side: String, near: bool) -> void:
	var lean: Dictionary = man._stumble_lean
	var upper := "upper_arm_" + side
	var lower := "forearm_" + side
	var wrist := "hand_" + side
	if man.hand_busy(side) or not man._hand_free(side):
		lean.erase(upper)
		lean.erase(lower)
		lean.erase(wrist)
		return
	var source := "l" if near else "r"
	var outward := -1.0 if side == "l" else 1.0
	# The near elbow folds as the shoulder comes back. The far arm
	# opens later, then hangs for a moment after the foot lands.
	var t := elapsed if near else elapsed - _lag
	var open := smoothstep(0.065, 0.28 if near else 0.39, t)
	var release := smoothstep(0.64 if near else 0.41, 1.39 if near else 0.94, t)
	var lift := open * (1.0 - release) * _strength
	var fold := smoothstep(0.085, 0.30 if near else 0.43, t) * (1.0 - smoothstep(0.79 if near else 0.54, 1.42 if near else 1.12, t)) * _strength
	var follow := smoothstep(0.08, 0.24, t)
	var sweep := 3.0 if near else 12.0
	# Momentum carries the free wrist past the hip, then back out in front.
	var swing := smoothstep(0.55, 0.89, t) * (1.0 - smoothstep(0.89, 1.14, t))
	var recoil := smoothstep(0.89, 1.10, t) * (1.0 - smoothstep(1.07, 1.31, t))
	var pendulum := (3.0 * swing if near else -10.0 * swing + 7.0 * recoil) * _strength
	lean[upper] = _turn_at("upper_arm_" + source, 0.24 if near else 0.67) * follow + Vector3(
			(12.0 if near else 11.0) * lift + pendulum, -outward * (9.0 if near else 3.0) * lift, outward * sweep * lift)
	lean[lower] = _turn_at("forearm_" + source, 0.28 if near else 0.49) * follow + Vector3(
			(50.0 if near else 14.0) * fold, 0.0, -outward * (12.0 if near else 2.0) * fold)
	var loose := smoothstep(0.14, 0.35, t) * (1.0 - smoothstep(0.65, 1.25, t))
	lean[wrist] = _turn_at("hand_" + source, 0.58) * follow + Vector3(-9.0, 0.0, 5.0 * outward) * loose * _strength


# Apply after the live pose so the head compensates for both trunk rotation
# and the underlying idle. Release without extending the gameplay stagger.
func _recover(man: HumanBody, t: float, weight: float) -> void:
	if not upper_recovery or man.pose != &"stand" or t >= 2.10 or man._clip != null:
		return
	var attention := smoothstep(0.39, 0.73, t) * (1.0 - smoothstep(1.27, 1.93, t)) * weight
	if attention > 0.0:
		var head := man.pivots.head as Node3D
		var neck := man.pivots.neck as Node3D
		var look := (_source - head.global_position).normalized()
		var front := -head.global_basis.z.normalized()
		if front.dot(look) > 0.4:
			var delta := Quaternion(front, look)
			var angle := minf(delta.get_angle(), deg_to_rad(34.0))
			if angle > 0.0001:
				var axis := delta.get_axis()
				neck.global_basis = Basis(axis, angle * attention * 0.51) * neck.global_basis
				head.global_basis = Basis(axis, angle * attention * 0.37) * head.global_basis
	# One open hand stays between them briefly. The other swings back to
	# rest sooner. Respect a reach or a newly occupied hand immediately.
	for side: String in ["l", "r"]:
		var near := side == lead
		var sign_side := -1.0 if side == "l" else 1.0
		if man.hand_busy(side) or not man._hand_free(side):
			continue
		var upper := man.pivots["upper_arm_" + side] as Node3D
		var lower := man.pivots["forearm_" + side] as Node3D
		var wrist := man.pivots["hand_" + side] as Node3D
		var rise := smoothstep(0.36 if near else 0.79, 0.70 if near else 1.12, t)
		var drop := smoothstep(1.26 if near else 1.14, 1.89 if near else 1.54, t)
		var bend := rise * (1.0 - drop) * _strength * weight
		var delay := 0.14 if near else 0.10
		var loose := rise * (1.0 - smoothstep(1.26 if near else 1.14, 1.95 if near else 1.58, t - delay)) * _strength * weight
		upper.rotate_object_local(Vector3.RIGHT, deg_to_rad((13.0 if near else 6.0) * bend))
		upper.rotate_object_local(Vector3.BACK, deg_to_rad(sign_side * (9.0 if near else 5.0) * bend))
		lower.rotate_object_local(Vector3.RIGHT, deg_to_rad((25.0 if near else 12.0) * loose))
		wrist.rotate_object_local(Vector3.RIGHT, deg_to_rad(-10.0 * loose))


func apply(man: HumanBody) -> void:
	man._step_shift = _shift
	man._rig.position += _shift
	man._rig.position.y = _base_y - _depth
	var travel := man.global_position - _origin
	for side: String in ["l", "r"]:
		var first := side == lead
		var lift := _event("lead_lift", 0.12) if first else _event("follow_lift", 0.68)
		var peak := _event("lead_peak", 0.46) if first else _event("follow_peak", 1.16)
		var land := _event("lead_land", 0.73) if first else _event("follow_land", 1.38)
		var t := smoothstep(lift, land, _clock)
		var arc := smoothstep(lift, peak, _clock) * (1.0 - smoothstep(peak, land, _clock))
		var stride := _first if first else _second
		var boot: Transform3D = _starts[side]
		var target := boot.origin + stride * t
		target.y += travel.y + (0.089 if first else 0.075) * arc * _strength
		var tip := _turn_at("foot_l" if first else "foot_r", arc * 0.52)
		boot.basis *= Basis.from_euler(tip * (PI / 180.0))
		boot.origin = target
		_targets[0 if side == "l" else 1] = boot
	_plant(man, 1.0)
	_recover(man, elapsed, 1.0)


func _plant(man: HumanBody, weight: float) -> void:
	# Idle pelvis rotation can bring a locked ankle out of reach. Limit hip
	# height before either leg is solved so one leg cannot undo the other.
	var lower := 0.0
	for i in 2:
		var side := "l" if i == 0 else "r"
		var hip := (man.pivots["thigh_" + side] as Node3D).global_position
		var knee := (man.pivots["shin_" + side] as Node3D).global_position
		var ankle := (man.pivots["foot_" + side] as Node3D).global_position
		var length := hip.distance_to(knee) + knee.distance_to(ankle) - 0.004
		var offset: Vector3 = hip - _targets[i].origin
		var height := sqrt(maxf(0.0, length * length - offset.x * offset.x - offset.z * offset.z))
		lower = maxf(lower, offset.y - height)
	man._rig.position.y -= minf(lower, 0.065) * weight
	for i in 2:
		var boot: Transform3D = _targets[i]
		Catch.solve_leg(man, "l" if i == 0 else "r", boot.origin, boot.basis, weight)


# Finish the gameplay stagger on schedule. Keep the stance only while idle.
func rest_at(man: HumanBody) -> void:
	_rest = man.global_transform


func hold(man: HumanBody, dt: float) -> bool:
	if man.global_position.distance_to(_rest.origin) > 0.24:
		return false
	if _release > 0.0 or man.pose != &"stand" or man.move_speed > 0.05 or man.gait != &"" or not man.global_transform.is_equal_approx(_rest):
		_release += dt
	var mix := 1.0 - smoothstep(0.0, 0.14, _release)
	if mix <= 0.0:
		return false
	man._rig.position.y = lerpf(man._rig.position.y, _base_y - _depth, mix)
	_plant(man, mix)
	if upper_recovery and END + _after < 2.10:
		_recover(man, END + _after, mix)
		_after += dt
	return true


func done() -> bool:
	return elapsed >= END
