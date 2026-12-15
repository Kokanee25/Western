class_name PlayerTorso
extends RefCounted
## The body under the head (#1911, phase 1): a virtual torso that carries the shoulders, and the two
## arms that hang from them, moving as a grown man's do while the head holds the horizon. Stepped by
## PlayerMotion every physics frame, on its clock (`steps`: a footfall each whole step), from what the
## body did that frame; read by the empty hands (PlayerArmSwing) and the gun (PlayerMotion.hand_pos).
##
## The torso: the shoulders turn against the stride (the right forward as the left foot goes), the
## chest's weight goes over the planted foot, it sinks as each foot takes the weight, leans into a push
## off and rises back against a stop (one small rock, then still), and lags a turn of the view; plus
## whatever of the stride the steady head didn't keep (PlayerMotion gives it).
## The arms: each fist on a curved path, not one wave: forward and up and a little in at the front with
## the elbow bending, back and lower and straighter behind; the height trailing the reach; the wrist
## trailing the forearm; the left the lesser arm, a touch smaller and later; the ends of the swing
## lingering; and after a stop the swing dies away on its own clock instead of freezing.
## Each part on its own spring (chest, lean, twist, arm, wrist), so they answer at different times.
## Every number is LocomotionTuning's. Ideas (not code): the counter-rotation of the shoulders against
## the pelvis in human gait (Perry, "Gait Analysis"), and the usual layered-spring procedural
## first-person animation.

## The chest's offset from where it rides under a still head (m; camera space, x right, y up, -z ahead).
var chest := Vector3.ZERO
## Shoulders' turn (degrees; + the right shoulder forward, as the torso turns left).
var twist := 0.0
## Forward lean (degrees; + leaning forward).
var lean := 0.0
## The body's roll under the head (degrees; + to the left, as PlayerMotion.head_turn.z).
var roll := 0.0
## Each fist's offset from where it hangs (m, camera space) and its turn (degrees), [right, left].
var arm_pos: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var arm_rot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## How open each fist is (-1 closed at the back of its swing .. 1 open at the front; × the swing), [right, left].
var fist: Array[float] = [0.0, 0.0]
## How much the arms swing (0 still .. 1 a full run), dying away after a stop.
var swing := 0.0

var _chest_y := PlayerMotion.Spring.new()
var _chest_x := PlayerMotion.Spring.new()
var _lean := PlayerMotion.Spring.new()
var _twist := PlayerMotion.Spring.new()
var _arm: Array = []    # [right, left]: [x, y, z] springs
var _wrist: Array = []  # [right, left]
## The arms' own clock (steps): the player's steps while he moves; after a stop it runs on, slowing.
var _clock := 0.0
var _rate := 0.0
var _last_steps := 0.0
var _started := false
var _half := 0.2


func _init() -> void:
	for i in 2:
		_arm.append([PlayerMotion.Spring.new(), PlayerMotion.Spring.new(), PlayerMotion.Spring.new()])
		_wrist.append(PlayerMotion.Spring.new())


## One physics frame. `steps` the clock; `moving` on the ground and going (the steps advancing);
## `run_k` 0 walk .. 1 full run; `strength` 0 still .. 1 walking or faster; `accel_fwd` the push
## ahead (m/s², + speeding up forward); `yaw_rate` the view's turn (degrees/s, + right); `footfall`
## a foot came down; `rel` the stride the head didn't keep (m: x side, y bob) and `rel_roll` (degrees).
func step(k: LocomotionTuning, delta: float, steps: float, moving: bool, run_k: float, strength: float,
		accel_fwd: float, yaw_rate: float, footfall: bool, rel: Vector2, rel_roll: float) -> void:
	if not _started:
		_started = true
		_last_steps = steps
		_clock = steps
	_half = k.shoulder_half_width
	var stride := sin(PI * steps)
	# The torso. The shoulders turn with the stride on a spring (a beat behind the hips), and lag a turn.
	var twist_amp := lerpf(k.twist_walk, k.twist_run, run_k) * strength
	var lag := clampf(yaw_rate / 100.0 * k.turn_lag, -k.turn_lag_max, k.turn_lag_max)
	twist = _twist.step(stride * twist_amp + lag, delta, k.twist_hz, k.twist_damping)
	# Weight over the planted foot (it's over the right as the head swings right: PlayerMotion's side).
	var shift := stride * k.weight_shift * run_k * strength
	if footfall:
		_chest_y.kick(-k.footfall_sink * strength * lerpf(0.5, 1.0, run_k))
	var sink := _chest_y.step(0.0, delta, k.chest_hz, k.chest_damping)
	var sway := _chest_x.step(shift, delta, k.chest_hz, k.chest_damping)
	lean = _lean.step(clampf(accel_fwd * k.lean_per_accel / 9.0, -k.lean_max, k.lean_max),
			delta, k.lean_hz, k.lean_damping)
	# Leaning swings the shoulders ahead and down about the hips (~0.55 m below them).
	var lr := deg_to_rad(lean)
	chest = Vector3(rel.x + sway, rel.y + sink - 0.55 * (1.0 - cos(lr)), -0.55 * sin(lr))
	roll = rel_roll
	_arms(k, delta, steps, moving, run_k, strength)


## A shoulder's offset (m, camera space) as the torso carries it: the chest, the roll and the twist.
func shoulder(right: bool) -> Vector3:
	var s := 1.0 if right else -1.0
	return chest + Vector3(0.0, sin(deg_to_rad(roll)) * _half * s, -sin(deg_to_rad(twist)) * _half * s)


func _arms(k: LocomotionTuning, delta: float, steps: float, moving: bool, run_k: float, strength: float) -> void:
	# The clock: the steps while moving (any offset left from a stop eases back to a whole stride, so
	# the arms rejoin the feet without a jump); after a stop it runs on at a dying rate.
	var prev := _last_steps
	var dsteps := steps - prev
	_last_steps = steps
	var tau := maxf(k.settle_s, 0.05) / 3.0
	if moving and dsteps > 0.0:
		_rate = dsteps / maxf(delta, 0.0001)
		var off := _clock - prev
		off = move_toward(off, roundf(off / 2.0) * 2.0, delta * 0.5)
		_clock = steps + off
		var want := lerpf(0.35, 1.0, run_k) * strength
		swing = move_toward(swing, want, delta * 3.0) if want > swing else lerpf(want, swing, exp(-delta / tau))
	else:
		_rate *= exp(-delta / tau)
		_clock += _rate * delta
		swing *= exp(-delta / tau)
	for i in 2:
		var right := i == 0
		var s := 1.0 if right else -1.0
		var late := 0.0 if right else k.left_phase_late * 2.0  # (a stride is two steps)
		# Each arm's reach wanders a little over several strides (the two never the same, never mirrored).
		var vary := 1.0 + k.swing_vary * sin(_clock * 0.37 * TAU * 0.5 + (0.0 if right else 2.1))
		var reach := k.swing_reach * swing * vary * (1.0 if right else 1.0 - k.left_reach_less)
		var th := PI * (_clock - late)
		var f := _ease(s * sin(th), k.swing_ease)  # 1: this fist at the front of its swing
		var fr := s * sin(th - PI * _rate * k.rise_delay)  # the height, a little behind
		var front := maxf(f, 0.0)
		var back := maxf(-f, 0.0)
		var target := Vector3(-s * k.swing_inward * swing * front * front + s * k.elbow_out * swing * back,
				k.swing_rise * swing * (fr + 1.0) * 0.5 + k.swing_arc * swing * f * f,
				-reach * f + k.elbow_flex * swing * front) + shoulder(right)
		var a: Array = _arm[i]
		arm_pos[i] = Vector3((a[0] as PlayerMotion.Spring).step(target.x, delta, k.arm_hz, k.arm_damping),
				(a[1] as PlayerMotion.Spring).step(target.y, delta, k.arm_hz, k.arm_damping),
				(a[2] as PlayerMotion.Spring).step(target.z, delta, k.arm_hz, k.arm_damping))
		var wr := (_wrist[i] as PlayerMotion.Spring).step(-k.wrist_deg * f * swing, delta, k.wrist_hz, k.wrist_damping)
		# The forearm rolls a quarter stride behind the swing; the fist opens as it comes forward.
		var rl := k.wrist_roll * swing * sin(th - PI * 0.5) * s
		arm_rot[i] = Vector3(k.swing_deg * f * swing + wr, -twist * 0.5, roll * 0.5 + rl)
		fist[i] = f * swing


## The ends of the swing linger: `u` -1..1 pushed out towards its ends by `ease`.
static func _ease(u: float, ease: float) -> float:
	return lerpf(u, signf(u) * sqrt(absf(u)), ease)


## The arms have stopped swinging: their springs at rest and the swing died away.
func settled() -> bool:
	for i in 2:
		for sp: PlayerMotion.Spring in _arm[i]:
			if absf(sp.v) > 0.01:
				return false
	return swing < 0.05
