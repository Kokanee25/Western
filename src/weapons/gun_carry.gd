class_name GunCarry
extends RefCounted
## How a gun is carried on the move (#1885; Sean: "held as a man would when walking, running and
## kicking, not stuck out in front of the screen"). Standing, the gun sits at its ready (the hip pose
## each gun has); walking it drops to a carry (the pistol low and in by the hip, muzzle down-forward;
## the rifle and shotgun across the body at a low port, muzzle up-left); running it goes further
## (the pistol low at the side swinging with the arm; the long guns at a high port across the chest);
## in a kick it's pulled in as at a run. The sights (aim) or a squeeze bring it back up to the ready.
##
## Procedural, from dials (config/gun_carry.json, a block a gun; mocap is paused, #1653): an amount
## 0 (ready) .. 1 (carried) that moves at a set rate each way, eased at both ends, so nothing snaps;
## the walk and run carries blended by the gait; a swing with the stride; a jolt on landing.
##
## Never fakes the aim: a squeeze with the gun carried is kept (`hold_shot`) and the ball goes only
## once the gun's back up (`raised`), so the first shot from a run costs the moment it takes to
## bring the gun up; and what's left of the carry's turn goes on the shot's line (`aim_off`).

const PATH := "res://config/gun_carry.json"

## Which block of the file: &"pistol", &"rifle", &"shotgun".
var kind := &"pistol"
## 0 = at the ready, 1 = fully carried (linear; `eased()` is what's drawn).
var amount := 0.0
## 0 = the walk's carry, 1 = the run's.
var run := 0.0
## Seconds since the gun was last used (a shot, the sights): it stays up a while after.
var since_used := 99.0
## A squeeze waiting for the gun to come up (seconds it's kept).
var held_shot := 0.0
## Tests and the posing tool: hold the carry here (amount, run) instead of from the gait; x < 0 = off.
var forced := Vector2(-1.0, 0.0)
## This frame's offsets from the ready pose (camera space: m, degrees).
var pos := Vector3.ZERO
var rot := Vector3.ZERO
## The landing's jolt (degrees, muzzle down), a spring.
var _jolt := 0.0
var _jolt_v := 0.0
var _d := {}
var _g := {}

static var _file := {}


func _init(gun_kind: StringName = &"pistol") -> void:
	kind = gun_kind
	_d = data(kind)
	_g = gait()


## The file's block for `gun_kind` (an `as` block is the named one with its own keys on top).
static func data(gun_kind: StringName) -> Dictionary:
	var f := _load()
	var d: Dictionary = f.get(String(gun_kind), f.get("pistol", {}))
	if d.has("as"):
		var base: Dictionary = (f.get(String(d["as"]), {}) as Dictionary).duplicate()
		for k in d:
			if k != "as":
				base[k] = d[k]
		return base
	return d


static func gait() -> Dictionary:
	return _load().get("gait", {})


static func _load() -> Dictionary:
	if _file.is_empty():
		var txt := FileAccess.get_file_as_string(PATH)
		var parsed: Variant = JSON.parse_string(txt)
		_file = parsed if parsed is Dictionary else {"gait": {}}
	return _file


func num(key: String, fallback: float) -> float:
	return float(_d.get(key, fallback))


func vec(key: String) -> Vector3:
	var a: Array = _d.get(key, [0.0, 0.0, 0.0])
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _gnum(key: String, fallback: float) -> float:
	return float(_g.get(key, fallback))


## The carry as drawn: eased at both ends (no jump as it starts or stops moving).
func eased() -> float:
	# Smoother than a smoothstep at both ends (#1936: the critic saw a jump between the port and the rest).
	var a := clampf(amount, 0.0, 1.0)
	return a * a * a * (a * (a * 6.0 - 15.0) + 10.0)


## Up enough to shoot: what's left of the carry's turn is a fraction of a degree.
func raised() -> bool:
	return amount <= _gnum("fire_at", 0.06)


## The gun was used (fired, or the sights taken): it stays up `ready_hold` at a walk.
func used() -> void:
	since_used = 0.0


## A squeeze with the gun not up: kept while it comes up. True if the shot must wait.
func hold_shot() -> bool:
	if raised():
		return false
	held_shot = _gnum("raise_buffer", 1.0)
	return true


## A kept squeeze is due now (the gun's up): taken off the books.
func take_shot() -> bool:
	if held_shot > 0.0 and raised():
		held_shot = 0.0
		return true
	return false


## Where the carry is heading from the gait: 0 still, aimed, about to shoot or just used at a walk;
## the walk's carry at a walk; the run's at a run or in a kick (`kicking`).
## `speed` m/s on the ground, `walk_speed`/`run_speed` the player's, `crouching` carries less.
func target(speed: float, walk_speed: float, run_speed: float, crouching: bool, aiming: bool,
		kicking: bool) -> Vector2:
	var run_k := clampf(inverse_lerp(walk_speed, run_speed, speed), 0.0, 1.0)
	if crouching:
		run_k = 0.0
	if kicking:
		return Vector2(1.0, 1.0)
	if aiming or held_shot > 0.0:
		return Vector2(0.0, run)
	var from := _gnum("carry_speed", 0.6)
	var walk_w := clampf(inverse_lerp(from, from + 0.6, speed), 0.0, 1.0)
	if since_used < num("ready_hold", 2.5):
		walk_w = 0.0
	if crouching:
		walk_w *= _gnum("crouch_carry", 0.4)
	return Vector2(maxf(walk_w, run_k), run_k)


## One frame. `want` from `target()`; `steps` the player's stride count (PlayerMotion.steps),
## `stride` how much of a stride the swing takes (0 still .. 1 moving), `landed` a landing's fall
## speed this frame (m/s, 0 = none).
func step(delta: float, want: Vector2, steps: float, stride: float, landed: float) -> void:
	since_used += delta
	held_shot = maxf(held_shot - delta, 0.0)
	if forced.x >= 0.0:
		want = forced
	var up_rate := 1.0 / maxf(num("raise_time", 0.25), 0.02)
	var down_rate := 1.0 / maxf(num("lower_time", 0.6), 0.02)
	amount = move_toward(amount, want.x, delta * (up_rate if want.x < amount else down_rate))
	if forced.x >= 0.0:
		amount = forced.x
	run = move_toward(run, want.y, delta / maxf(_gnum("run_blend_time", 0.3), 0.02))
	if forced.x >= 0.0:
		run = forced.y
	if landed > 0.5:
		_jolt_v -= minf(landed * num("land_jolt", 2.5), num("land_jolt_max", 9.0)) * 30.0
	# A stiff spring that dips the muzzle and comes back (about a fifth of a second).
	var w := TAU * 4.0
	var n := maxi(1, ceili(delta / 0.005))
	var h := delta / n
	for i in n:
		_jolt_v += (-w * w * _jolt - 2.0 * 0.6 * w * _jolt_v) * h
		_jolt += _jolt_v * h
	var c := eased()
	var r := run * run * run * (run * (run * 6.0 - 15.0) + 10.0)
	pos = vec("walk_pos").lerp(vec("run_pos"), r) * c
	rot = vec("walk_rot").lerp(vec("run_rot"), r) * c
	# The stride: a swing once a step pair (left foot, right foot), the pitch once a step.
	var sw := vec("swing_walk").lerp(vec("swing"), r) * c * clampf(stride, 0.0, 1.0)
	var side := sin(PI * steps)
	var pitch := -absf(side) * sw.x + sw.x * 0.5
	if kind == &"pistol":
		# One hand (#1911): the Colt swings with the arm, one wave a stride with a small accent as each
		# foot lands, not a bounce on every step at full height.
		var k := LocomotionTuning.current()
		pitch = sw.x * (k.pistol_wave * side + k.pistol_accent * (0.5 - absf(side)))
	rot += Vector3(pitch, side * sw.y, side * sw.z)
	rot.x += _jolt


## The carry's turn of the gun as the shot's line takes it (degrees: x to the right, y up).
func aim_off() -> Vector2:
	return Vector2(-rot.y, rot.x)


## How the steps push this gun (PlayerMotion's hand_pos times this) and how it lags a turn.
func bob() -> float:
	return num("bob", 1.0)


func lag() -> float:
	return num("lag", 1.0)
