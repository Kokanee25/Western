extends RefCounted
## A backward recovery in open space. HumanBody owns collision, travel and falls.
## The captured ankles tell us WHEN to move. The live stance sets the distance.

const Catch = preload("res://src/bodies/stagger_catch.gd")
const END := 1.45
enum Response { SHORT, STANDARD, SCRAMBLE }
var response := Response.STANDARD
var brake := HumanBody.STAGGER_BRAKE
var _duration := END
var _third := Vector3.ZERO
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
	# Choose by remaining capacity, after HumanBody has ruled out a fall.
	# Leave the middle band and its clip sampling exactly as in 08C.
	if _strength < 0.74:
		response = Response.SHORT
		_duration = 0.92
	elif _strength > 0.95:
		response = Response.SCRAMBLE
		_duration = 2.04
		brake *= lerpf(0.82, 0.56, smoothstep(0.95, 1.0, _strength))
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
	if response != Response.STANDARD:
		_variant(man, dt, speed)
		return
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


# A single load on the short step, alternating supports on the scramble.
func _pulse(begin: float, peak: float, finish: float) -> float:
	return smoothstep(begin, peak, elapsed) * (1.0 - smoothstep(peak, finish, elapsed))


func _variant(man: HumanBody, dt: float, speed: float) -> void:
	var hard := response == Response.SCRAMBLE
	var side := -1.0 if lead == "l" else 1.0
	var t := elapsed
	var load := _pulse(0.245, 0.41, 0.65)
	var second := _pulse(0.39, 0.61, 0.84) if hard else 0.0
	var last := _pulse(0.63, 1.06, 1.83) if hard else 0.0
	var drive := _pulse(0.035, 0.17, 0.43)
	var ease := 1.0 - smoothstep(_duration - 0.40, _duration, t)
	var low := smoothstep(0.025, 0.28, t) * (1.0 - smoothstep(1.07, 1.66, t))
	var travel := (man.global_position - _origin).slide(Vector3.UP)
	var direction: Vector3 = man._stumble.dir
	var lateral := man.global_basis.x * side
	# Forecast each landing from remaining speed. Freeze the target on
	# contact so later braking cannot drag a planted shoe along the floor.
	var remaining := speed * speed / (2.0 * brake)
	if not _grounded:
		var reach := remaining * 0.16 + 0.009 if hard else remaining + 0.093 * _strength
		_first = travel + direction * reach + lateral * (0.043 if hard else 0.021)
		_grounded = t >= (0.29 if hard else 0.35)
	if hard and t <= 0.54:
		_second = travel + direction * (remaining * 0.39) - lateral * 0.012
	if hard and t <= 0.955:
		_third = travel + direction * (remaining + 0.254) + lateral * 0.157
	var pitch_goal := (12.0 * load - 4.0 * second - 37.0 * last) if hard else -6.5 * load
	var left := dt
	while left > 0.0:
		var h := minf(left, 1.0 / 120.0)
		_pitch_speed += ((pitch_goal - _pitch) * 115.0 - _pitch_speed * (12.5 if hard else 16.0)) * h
		_turn_speed += (-_turn * 64.0 - _turn_speed * 10.0) * h
		_pitch += _pitch_speed * h
		_turn += _turn_speed * h
		left -= h
	if hard:
		# The first two hurried plants fall short. Let the hips pass the
		# support before the third boot reaches back and wide.
		var slip := _pulse(0.24, 0.665, 1.01)
		var buckle := _pulse(0.77, 1.075, 1.70)
		_shift.x = side * (0.040 * load - 0.041 * second + 0.168 * last)
		_shift.z = 0.117 * slip + 0.109 * last
		_depth = 0.066 * low + 0.032 * load + 0.053 * second + 0.067 * last + 0.182 * buckle
		_depth += 0.045 * smoothstep(0.64, 1.02, t)
	else:
		var cross_over := -0.032 * drive + 0.067 * _pulse(0.19, 0.455, 0.705)
		_shift = Vector3(side * cross_over, 0.0, 0.021 * load) * _strength
		_depth = 0.044 * load + 0.015 * drive + 0.012 * smoothstep(0.20, 0.65, t)
	var pitch := _pitch * ease
	var twist := _turn * ease - side * (9.0 * drive + 9.0 * load - 12.0 * second + 11.0 * last) * _strength
	var roll := side * (6.0 * drive - 7.0 * load + 8.0 * second - 10.0 * last) * _strength
	if hard:
		twist += side * (14.0 * second - 7.0 * last)
		roll += side * (5.0 * drive - 20.0 * _pulse(0.52, 1.00, 1.54))
	_clock = minf(1.38, maxf(0.0, t - 0.035) * 2.14)
	_pose = _clip.sample(_clock) if _clip != null else {}
	_gain = _strength * smoothstep(0.035, 0.16, t) * ease
	var lean: Dictionary = man._stumble_lean
	lean[&"pelvis"] = _turn_at("pelvis", 0.32) + Vector3(0.0, -twist * 0.30, -roll * 0.22)
	lean[&"abdomen"] = Vector3(pitch * 0.45, twist * 0.42, roll * 0.60)
	lean[&"chest"] = _turn_at("chest", 0.40) + Vector3(pitch * 0.55 - 3.0 * drive, twist * 0.88, roll * 0.62)
	lean[&"neck"] = Vector3(-pitch * 0.45 - 8.0 * drive - 5.0 * last, -twist * 0.73, -roll * 0.48)
	if hard:
		lean[&"neck"] += Vector3(-14.0 * second - 15.0 * last, 0.0, 0.0)
	for arm: String in ["l", "r"]:
		if man.hand_busy(arm) or not man._hand_free(arm):
			for joint: String in ["upper_arm_", "forearm_", "hand_"]:
				lean.erase(joint + arm)
			continue
		var near := arm == lead
		var out := -1.0 if arm == "l" else 1.0
		var flinch := _pulse(0.055, 0.23, 0.69) if near else _pulse(0.18, 0.425, 0.79)
		var extension := 0.0
		var reach := 0.0
		var fold := 0.0
		if hard:
			var fling := _pulse(0.21, 0.54, 0.97)
			var sweep := _pulse(0.46, 0.86, 1.59)
			extension = 15.0 * flinch + 34.0 * fling + 19.0 * last if near else 52.0 * flinch + 61.0 * sweep
			reach = 16.0 * flinch + 39.0 * fling - 30.0 * last if near else 24.0 * flinch - 18.0 * sweep
			fold = 48.0 * flinch + 11.0 * fling if near else 17.0 * flinch + 21.0 * sweep
		else:
			extension = (7.0 if near else 14.0) * flinch
			reach = (7.0 if near else -3.0) * flinch
			fold = (29.0 if near else 8.0) * flinch
		lean["upper_arm_" + arm] = Vector3(reach, -out * 7.0 * flinch, out * extension)
		lean["forearm_" + arm] = Vector3(fold, 0.0, -out * 0.18 * fold)
		lean["hand_" + arm] = Vector3(-0.20 * fold, out * 0.15 * extension, 0.0)


func _variant_boot(first: bool) -> Vector3:
	if not first and response == Response.SHORT:
		return Vector3.ZERO
	var third := first and elapsed > 0.56 and response == Response.SCRAMBLE
	var begin := 0.56 if third else (0.085 if first else 0.30)
	var finish := 0.955 if third else (0.29 if first else 0.54)
	if response == Response.SHORT:
		finish = 0.35
	var start := _first if third else Vector3.ZERO
	var end := _third if third else (_first if first else _second)
	var lift := (0.046 if response == Response.SHORT else (0.084 if third else (0.071 if first else 0.048)))
	return start.lerp(end, smoothstep(begin, finish, elapsed)) + Vector3.UP * lift * _pulse(begin, lerpf(begin, finish, 0.54), finish)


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
	if response == Response.SCRAMBLE:
		# During the near fall his attention drops to his footing.
		attention *= smoothstep(0.78, 1.14, t)
		weight *= smoothstep(0.88, 1.19, t)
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
		if response != Response.STANDARD:
			var plant: Transform3D = _starts[side]
			var stride := _variant_boot(first)
			plant.origin += stride + Vector3.UP * travel.y
			# Let the toe hang while the boot is clear. Return to its
			# exact starting angle on contact.
			plant.basis *= Basis(Vector3.RIGHT, -1.02 * stride.y)
			_targets[0 if side == "l" else 1] = plant
			continue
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
	_recover(man, _recovery_clock(elapsed), 1.0)
	if response == Response.SCRAMBLE:
		_reach_down(man)


func _reach_down(man: HumanBody) -> void:
	# A protective reach, not an anchor. Aim the free arm down relative
	# to gravity as the trunk tips. No fabricated contact or pull.
	var k := _pulse(0.60, 1.04, 1.52)
	if k == 0.0 or man.hand_busy(lead) or not man._hand_free(lead):
		return
	var shoulder := man.pivots["upper_arm_" + lead] as Node3D
	var hand := man.pivots["hand_" + lead] as Node3D
	var arm := (hand.global_position - shoulder.global_position).normalized()
	var dir := (man.global_basis * Vector3(-0.12 if lead == "l" else 0.12, -1.0, -0.33)).normalized()
	var q := Quaternion.IDENTITY.slerp(Quaternion(arm, dir), k)
	shoulder.global_basis = Basis(q) * shoulder.global_basis


func _recovery_clock(t: float) -> float:
	if response == Response.STANDARD:
		return t
	return t * END / _duration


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
	if upper_recovery and _recovery_clock(_duration + _after) < 2.10:
		_recover(man, _recovery_clock(_duration + _after), mix)
		_after += dt
	return true


func done() -> bool:
	return elapsed >= _duration
