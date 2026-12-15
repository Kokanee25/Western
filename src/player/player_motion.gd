class_name PlayerMotion
extends RefCounted
## How a man with weight in boots moves the eyes and the gun: steps (a footfall each, the head low
## and dropped on the heel strike, high over the planted foot, side to side once a stride), a lean
## into strafes and turns and into a push off, a dip on landing, a crouch that sinks and a stand
## that rises (springs, not slides), a winded man's breath heaving him, and the gun lagging the
## view and riding the steps. The Player steps it every physics frame and reads the offsets; the
## guns read `hand_pos`/`hand_turn`. Every number is in PlayerTuning ("Steps" onward).
## Ideas (not code) from the way weighty first-person games are usually described: footfall-timed
## bob with a sharp low, camera roll into strafes, spring-driven landing and crouch, weapon lag.

## Footfalls taken (whole steps; the fraction is how far into the next one).
var steps := 0.0
## Where the eyes are above the feet (m), sprung towards standing or crouched.
var eye_height := 1.64
## Flat on the ground (the player's crawl): the eyes go to crawl_eye_height, the steps crawl_step.
var crawling := false
## Sat in a chair (PlayerSeat): the eyes go to seat_eye_height.
var seated := false
## Offsets this frame: the head's position (m; x to the right, y up) and turn (degrees: x pitch up,
## z roll to the left).
var head_pos := Vector3.ZERO
var head_turn := Vector3.ZERO
## The gun in your hands: where it's pushed off its pose (m, camera space) and how far it's turned
## off your line of sight (degrees: x to the right, y up; the shot goes with it).
var hand_pos := Vector3.ZERO
var hand_turn := Vector2.ZERO
## What's in your hands pushed out ahead of you this far (m: a shove with the shotgun held across,
## PlayerShove), on top of the rest.
var push_out := 0.0
## True on the frame a foot comes down.
var footfall := false
## What that footfall was (#1927, layer 5): &"step" in stride, &"settle" the trailing foot set down
## as you stop (a stop ends on a foot), &"plant" a stop from a jog or more (the braking foot).
var footfall_kind := &"step"
## The pace a plant braked from (m/s; 0 on any other frame).
var plant := 0.0
## The ground's rise over the way you go (m per m, + up): stairs and slopes. The Player sets it
## each frame from how far you rose; steps go shorter on it (layer 5).
var grade := 0.0
## The last landing's fall speed (m/s, for tests and the bridge).
var last_landing := 0.0
## This frame's landing's fall speed (m/s; 0 on any other frame): the gun's jolt (GunCarry).
var landed := 0.0
## The body under the head (#1911): the torso, shoulders and empty arms (PlayerTorso), and its dials.
var torso := PlayerTorso.new()
var loco := LocomotionTuning.current()

var _dip := Spring.new()
## The foot's own dip (steps, a push off and a stop's last foot): longer and gentler than a landing's.
var _foot := Spring.new()
## The lateral carry (a strafe's or reversal's momentum) and last frame's grade.
var _carry := Spring.new()
var _grade_prev := 0.0
var _pushing := false
var _eye := Spring.new()
var _roll := Spring.new()
var _tilt := Spring.new()
var _hand_x := Spring.new()
var _hand_y := Spring.new()
var _hand_z := Spring.new()
var _look := Vector2.ZERO
var _was_on_floor := true
var _last_velocity := Vector3.ZERO
var _breath := 0.0
## The eyes still below where a step up put them (m, negative), easing back.
var _step_lag := 0.0
## The gait's strength (0 still .. 1 walking or faster), eased down so a stop's last step plays out.
var _gait := 0.0
## The fastest you've been lately (m/s, falling off over a second or so): what a stop braked from.
var _recent := 0.0
## The head carried on ahead by a stop, back by a push off (m, + back): its inertia (layer 4).
var _surge := Spring.new()
## Stood still on a foot: the next step from here is a setting off.
var _still := true
var _last_speed := 0.0
## Braking hard from a jog or more, and whether this stop's plant has come down yet.
var _braking := false
var _planted := false
var _aim_k := 1.0
## The view's turn this frame (degrees/s, + right): a hard turn on a footfall scuffs the sole.
var turn_rate := 0.0


## A damped spring (natural frequency in Hz, damping ratio 1 = no overshoot) for one number.
class Spring:
	var x := 0.0
	var v := 0.0

	func step(target: float, delta: float, hz: float, damping: float) -> float:
		var w := TAU * maxf(hz, 0.01)
		v += (-w * w * (x - target) - 2.0 * damping * w * v) * delta
		x += v * delta
		return x

	func kick(dv: float) -> void:
		v += dv


## The body was lifted onto a step this frame: the eyes follow it up over a moment.
func stepped(gained: float) -> void:
	_step_lag = maxf(_step_lag - gained, -0.3)
	# The leg takes the lift: the head drops as the body goes up (#1936: a step up had no compression).
	_foot.kick(-gained * loco.step_up_dip)


## A blow landing through you (your shove or kick meeting something): the head jolts down by
## this (m/s on the dip's spring) and comes back.
func thump(dv: float) -> void:
	_dip.kick(-dv)


func reset(eye: float) -> void:
	eye_height = eye
	_eye.x = eye
	_eye.v = 0.0


## The view turned this much since the last frame (degrees: x right, y up); the gun lags it.
func looked(delta_degrees: Vector2) -> void:
	_look += delta_degrees


## The step length (m) at this speed: short and quick crouched, longer as he runs.
static func step_length(t: PlayerTuning, speed: float, crouching: bool, crawling := false) -> float:
	if crawling:
		return t.step_crawl
	if crouching:
		return t.step_crouch
	if speed <= t.walk_speed:
		return t.step_walk * lerpf(0.7, 1.0, clampf(speed / maxf(t.walk_speed, 0.01), 0.0, 1.0))
	return lerpf(t.step_walk, t.step_run, clampf(inverse_lerp(t.walk_speed, t.run_speed, speed), 0.0, 1.0))


## One physics frame. `local_velocity` is the player's velocity in its own frame (x right, -z
## forward); `fall_speed` how fast he was coming down before this frame's move (m/s, positive down).
func step(t: PlayerTuning, delta: float, local_velocity: Vector3, on_floor: bool, crouching: bool,
		aiming: bool, winded: float, fall_speed: float) -> void:
	var flat := Vector2(local_velocity.x, local_velocity.z)
	var speed := flat.length()
	var walk := maxf(t.walk_speed, 0.01)
	var k := loco
	_recent = maxf(speed, _recent - delta * k.brake_memory)
	# Braking hard out of a jog or a run: the next foot down is the plant (once a stop).
	var slowing := (_last_speed - speed) / maxf(delta, 0.001)
	_last_speed = speed
	if slowing > k.plant_brake and _recent > k.plant_from and on_floor:
		_braking = true
	elif slowing < 0.5 and speed > 0.2:
		_braking = false
		_planted = false
	# Steps (layer 2): a footfall each time the count passes a whole number, by the ground covered.
	footfall = false
	footfall_kind = &"step"
	plant = 0.0
	var moving := on_floor and speed > 0.2
	if moving:
		if _still:
			# Setting off from still: the first step is a short one, its foot down part of a step on.
			_still = false
			steps = floorf(steps) + k.first_step
		var before := steps
		steps += speed * delta / _step_on_grade(k, step_length(t, speed, crouching, crawling), speed)
		footfall = floorf(steps) > floorf(before)
		if footfall and _braking and not _planted:
			_planted = true
			footfall_kind = &"plant"
			plant = _recent
	elif on_floor:
		# Stopping (#1927): the step you were in finishes, the trailing foot coming down beside the other,
		# so a stop ends on a foot instead of freezing mid-stride; barely begun, it's taken back instead.
		var ph := fposmod(steps, 1.0)
		if ph > k.settle_back:
			var before := steps
			steps = minf(steps + k.settle_rate * delta, floorf(steps) + 1.0)
			if floorf(steps) > floorf(before):
				footfall = true
				footfall_kind = &"settle"
				if _braking and not _planted:
					_planted = true
					footfall_kind = &"plant"
					plant = _recent
		elif ph > 0.0:
			steps = maxf(steps - k.settle_rate * delta, floorf(steps))
		if fposmod(steps, 1.0) == 0.0 and _gait < 0.05:
			_still = true
	var phase := fposmod(steps, 1.0)
	var run_k := clampf(inverse_lerp(t.walk_speed, t.run_speed, speed), 0.0, 1.0)
	var strength := clampf(speed / walk, 0.0, 1.0) if on_floor else 0.0
	if crouching:
		strength *= t.bob_crouch
	# The gait's strength comes up with the pace and goes down over the last step, not at once.
	_gait = strength if strength >= _gait else lerpf(strength, _gait, exp(-delta / maxf(k.gait_fade_s, 0.01)))
	if not on_floor:
		_gait = 0.0
	strength = _gait
	var on_stairs := clampf((absf(grade) - k.grade_from) / maxf(k.grade_full - k.grade_from, 0.01), 0.0, 1.0)
	var amp := lerpf(t.bob_walk, t.bob_run, run_k) * strength * (1.0 + k.stair_bob * on_stairs)
	# The head's path over a step (layer 3): each footfall's contact shape, not a rectified sine. Walking
	# the body is lowest just after the heel strikes and highest over the planted foot; running, lowest
	# mid-stance a moment after the foot lands and highest in flight. Sharpness makes the fall into
	# the low quicker than the rise out of it (a compression, then a slower recovery).
	var sharp := t.bob_sharpness * lerpf(1.0, 0.5, run_k)  # (the run's flight evens it out)
	var bob := amp * lerpf(_contact(phase, k.walk_low, k.walk_high, sharp),
			_contact(phase, k.run_low, k.run_high, sharp), run_k)
	# Over the planted foot once a stride: less at a run (the feet land nearer the line).
	var side := sin(PI * steps) * t.bob_side * strength * lerpf(1.0, k.run_side, run_k)
	# The weight landing on each foot drops the head a little more; a landing a lot more; a plant
	# (braking out of a jog or a run) by how hard you were going.
	if footfall:
		# The two feet differ a little (the right heavier), and on stairs each step is felt: a descent's firmer.
		var foot := 1.0 + (k.foot_asym if int(floorf(steps)) % 2 == 0 else -k.foot_asym)
		var stair := lerpf(1.0, k.stair_thud * (k.stair_down_mult if grade < 0.0 else 1.0), on_stairs)
		_foot.kick(-t.step_thud * strength * lerpf(1.0, 1.6, run_k) * loco.head_keeps_bob * k.thud_mult * foot * stair)
		if plant > 0.0:
			_foot.kick(-t.step_thud * k.plant_dip * clampf(plant / maxf(t.run_speed, 0.01), 0.0, 1.0))
		elif footfall_kind == &"settle":
			# A stop's last foot takes the weight: a readable settle, by the pace he came from.
			_foot.kick(-k.stop_dip * t.step_thud * 4.0 * clampf(_recent / maxf(t.run_speed, 0.01), 0.15, 1.0))
	landed = 0.0
	if on_floor and not _was_on_floor and fall_speed > 0.5:
		last_landing = fall_speed
		landed = fall_speed
		var depth := minf(fall_speed * t.land_dip, t.land_dip_max)
		_dip.kick(-depth * TAU * t.head_hz)
	_was_on_floor = on_floor
	var dip := _dip.step(0.0, delta, t.head_hz, t.head_damping) \
			+ _foot.step(0.0, delta, t.head_hz * k.foot_hz_mult, t.head_damping + k.foot_damping_add)
	# Crouching sinks, standing rises: a spring, so heavier settles slower and overshoots a touch.
	var target_eye := t.crawl_eye_height if crawling else (t.crouch_eye_height if crouching else t.stand_eye_height)
	if seated:
		target_eye = t.seat_eye_height
	eye_height = _eye.step(target_eye, delta, t.crouch_hz, t.crouch_damping)
	# Winded: his breath heaves him, deeper and faster the more winded.
	_breath += delta * t.breath_rate * (1.0 + winded * 1.5)
	var heave := sin(_breath * TAU) * t.breath_heave * winded
	_step_lag *= exp(-delta * t.step_ease)
	# The steady head (#1911): it keeps only part of the stride; the rest is the body moving under it.
	# Inertia (layer 4): a stop carries the head on a few cm and a push off leaves it back, on a spring
	# that comes back past once and settles.
	var accel := (local_velocity - _last_velocity) / maxf(delta, 0.001)
	_last_velocity = local_velocity
	var a_fwd := -accel.z if on_floor else 0.0  # + speeding up forward, - braking
	var push := a_fwd * k.surge * (k.surge_push if a_fwd > 0.0 else lerpf(0.5, 1.0, clampf(_recent / maxf(t.run_speed, 0.01), 0.0, 1.0)))
	var surge := _surge.step(clampf(push, -k.surge_max, k.surge_max), delta, k.surge_hz, k.surge_damping)
	# A push off: the weight goes forward onto the front foot (once, as the push begins).
	if on_floor and a_fwd > 1.5 and not _pushing and _recent < t.walk_speed * 1.2:
		_pushing = true
		_foot.kick(-k.push_dip * clampf(a_fwd / 6.0, 0.3, 1.0))
	elif a_fwd < 0.5:
		_pushing = false
	# A reversal or strafe change carries the head on the old way.
	var carry_to := clampf(-accel.x * k.lateral_carry, -k.lateral_max, k.lateral_max) if on_floor else 0.0
	var carry := _carry.step(carry_to, delta, k.surge_hz * 0.6, 0.9)
	head_pos = Vector3(side * loco.head_keeps_side + carry, bob * loco.head_keeps_bob + dip + heave + _step_lag, surge)
	# A slope that changes gives the view a nod (the crest, the foot of a rise).
	if on_floor:
		_tilt.kick(-absf(grade - _grade_prev) * k.slope_nod)
	_grade_prev = grade
	# Lean: roll into a strafe and into a turn (turning right at speed, he leans right); pitch down a
	# touch into a push off, and a nod as a stop brakes you (the head's weight going on), then back.
	var yaw_rate := _look.x / maxf(delta, 0.001) if on_floor else 0.0
	turn_rate = yaw_rate
	var turn := clampf(yaw_rate / 180.0, -2.0, 2.0) * clampf(speed / maxf(t.run_speed, 0.01), 0.0, 1.0)
	var stride_roll := sin(PI * steps) * t.bob_roll * strength
	var roll_target := -local_velocity.x * t.strafe_lean - turn * t.turn_lean \
			+ stride_roll * loco.head_keeps_roll
	var tilt_target := 0.0
	if on_floor:
		tilt_target = clampf(-a_fwd * t.accel_tilt if a_fwd > 0.0 else a_fwd * k.brake_nod, -t.tilt_max, t.tilt_max)
	# On the sights the body's motion shrinks to aim_motion: eased over a moment, never at once (#1927:
	# raised mid-stride, the instant switch jumped the gun ~5 cm in a frame).
	_aim_k = move_toward(_aim_k, t.aim_motion if aiming else 1.0, delta / 0.1)
	var aim_k := _aim_k
	torso.step(loco, delta, steps, on_floor and speed > 0.2, run_k, strength, -accel.z, yaw_rate, footfall,
			Vector2(side * (1.0 - loco.head_keeps_side), bob * (1.0 - loco.head_keeps_bob)),
			stride_roll * (1.0 - loco.head_keeps_roll))
	head_turn = Vector3(_tilt.step(tilt_target, delta, t.lean_hz, t.lean_damping), 0.0,
			_roll.step(roll_target * aim_k, delta, t.lean_hz, t.lean_damping))
	# The gun: it lags the view's turn, rides the steps (down on the footfall, across with the
	# stride), drops on a landing, and swings back against a push off.
	var lag := (-_look / maxf(delta, 0.001)) * t.hand_lag / 100.0
	lag = lag.limit_length(t.hand_lag_max)
	_look = Vector2.ZERO
	var hx := _hand_x.step(lag.x + side * 100.0 * t.hand_bob_turn, delta, t.hand_hz, t.hand_damping)
	var hy := _hand_y.step(lag.y + (bob + dip) * 100.0 * t.hand_bob_turn, delta, t.hand_hz, t.hand_damping)
	var hz := _hand_z.step(clampf(-accel.z * t.hand_push, -0.04, 0.04) if on_floor else 0.0, delta, t.hand_hz, t.hand_damping)
	# ...and rides the torso under the steady head: its turn goes on the shot's line (hand_turn is the aim's).
	hand_turn = (Vector2(hx, hy) - Vector2(torso.twist * loco.gun_twist, 0.0)) * aim_k
	hand_pos = (Vector3(side * t.hand_bob, (bob + dip) * t.hand_bob, hz) + torso.chest * loco.gun_rides_torso) * aim_k \
			+ Vector3(0.0, 0.0, -push_out)


## Up or down stairs and slopes the steps go shorter (a tread or two each), never quicker than a
## sprint's cadence.
func _step_on_grade(k: LocomotionTuning, length: float, speed: float) -> float:
	var g := clampf((absf(grade) - k.grade_from) / maxf(k.grade_full - k.grade_from, 0.01), 0.0, 1.0)
	if g <= 0.0:
		return length
	return maxf(lerpf(length, minf(k.stair_step, length), g), speed / maxf(k.max_cadence, 0.1))


## The head's height over a step (-1 low .. 1 high) at `phase` (0 the footfall): lowest at `low`, highest
## at `high` (shares of a step), a half-cosine up from the low and down into it; `sharp` 0..1 makes
## the way down into the low quicker at its end (the weight taken), smooth at both ends either way.
static func _contact(phase: float, low: float, high: float, sharp: float) -> float:
	var rise := fposmod(high - low, 1.0)
	var u := fposmod(phase - low, 1.0)
	if u < rise:
		return -cos(PI * u / maxf(rise, 0.01))
	return cos(PI * pow((u - rise) / maxf(1.0 - rise, 0.01), 1.0 + sharp))


func describe() -> String:
	return "step %.2f  head %.3f m  roll %.2f°  tilt %.2f°  gun %.2f°,%.2f°" % [steps, head_pos.y,
			head_turn.z, head_turn.x, hand_turn.x, hand_turn.y]
