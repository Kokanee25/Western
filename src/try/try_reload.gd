class_name TryReload
extends RefCounted
## `try fps on` (#2091): the Colt's two hand-overs as ChatGPT's "Reload 01" plays them (the Studio's
## `experiment/gun-fighter-handoff`, experiments/gun_fighter/source/Reload01/animation/Reload01.gd;
## made by ChatGPT, entry and return approved by Sean; ported here, its numbers kept). A layer over
## the game's own reload (RevolverViewmodel._animate_loading): as the left hand comes to the gun and
## as it leaves, the gun dips and rolls, the left comes in on a lower, wider sweep with its free
## fingers loose, the right lets go of the grip with a turn of the wrist, and both elbows swing out.
## Nothing of the gun's state or the controls is touched: `restore()` before the game writes the
## frame's pose, `apply_pose()` after it.

var _saved := {}
var _elbows := {}


func restore() -> void:
	for n: Node3D in _saved:
		if is_instance_valid(n):
			n.transform = _saved[n]
	for n: Variant in _elbows:
		if is_instance_valid(n):
			n.elbow_drop = _elbows[n]
	_saved.clear()
	_elbows.clear()


func _remember(n: Node3D) -> void:
	if not _saved.has(n):
		_saved[n] = n.transform


## `n` turned by `angles` (degrees, in `axes`) about `anchor` and moved by `delta` (in `axes`).
func _around(n: Node3D, anchor: Vector3, delta: Vector3, angles: Vector3, axes: Basis) -> void:
	_remember(n)
	var old := n.global_transform
	var turn := axes * Basis.from_euler(angles * PI / 180.0) * axes.inverse()
	n.global_transform = Transform3D(turn * old.basis, anchor + turn * (old.origin - anchor) + axes * delta)


## Small offsets on the free fingers only: the grip the game solved stays.
func _loosen(side: HeldHand, amount: float, phase: float, leaving: bool) -> void:
	if amount < 0.00001:
		return
	var k := 0
	for f: String in ["index", "middle", "ring", "little"]:
		var joints: Array = side.fingers.get(f, [])
		var wave := sin(phase * PI - 0.40 * k)
		var degrees := float([2.0, 6.0, 10.0, 12.0][k]) + wave * 3.5
		if leaving:
			degrees *= 0.72
		if leaving and side.right and f == "index":
			degrees = 39.0
		for i in mini(3, joints.size()):
			var joint := joints[i] as Node3D
			_remember(joint)
			var spread := (k - 1.5) * (1.4 if i == 0 else 0.0)
			var bend := degrees * float([0.32, 0.80, 0.50][i])
			joint.basis = joint.basis * Basis.from_euler(
					Vector3(spread, 0.0, bend * (-1.0 if side.right else 1.0)) * PI / 180.0 * amount)
		k += 1


## `u`: the game's hand-over blend (0 the right hand on the grip .. 1 the left holds it, the right at
## the gate); `leaving`: the gate shut again, the blend running back. `style` -1..1 a slower or
## quicker left hand.
func apply_pose(rig: Node3D, left_pivot: Node3D, left: HeldHand, right: HeldHand, u: float, leaving: bool,
		camera: Camera3D, style := 0.0) -> void:
	if u <= 0.01 or u >= 1.0 or camera == null or left == null or right == null \
			or left.wrist == null or right.wrist == null:
		return
	var axes := camera.global_basis.orthonormalized()
	var pace := clampf(style, -1.0, 1.0)
	var phase := u if not leaving else 1.0 - u
	var weight := pow(sin(PI * u), 2.0)
	var lead := sin(phase * PI * 2.0) * weight
	var mid: Vector3 = rig.global_position
	_around(rig, mid, Vector3(0.006 * lead, -0.009 * weight, 0.004 * weight),
			Vector3(-1.4 * weight, 1.0 * lead, 2.2 * lead), axes)
	var t := clampf(u / (0.428 + 0.016 * pace), 0.0, 1.0)
	if t < 1.0:
		var fade := pow(1.0 - t, 2.12)
		var sweep := pow(sin(t * PI), 2.0)
		var lateral := (-0.120 if leaving else -0.155) * fade - 0.013 * sweep
		var vertical := (-0.164 if leaving else -0.157) * fade + (0.001 if leaving else 0.006) * sweep
		_remember(left_pivot)
		left_pivot.position = rig.global_basis.orthonormalized().inverse() * axes \
				* Vector3(lateral, vertical, 0.045 * fade + 0.009 * sweep)
		var anchor: Vector3 = left.wrist.global_position
		_around(left, anchor, Vector3.ZERO, Vector3(-7.0 * fade, -13.0 * fade, 12.0 * fade + 4.0 * sweep), axes)
		_loosen(left, fade, t, leaving)
	var r := clampf((u - 0.60) / 0.40, 0.0, 1.0)
	if r > 0.0:
		var wave := pow(sin(PI * r), 2.0)
		var late := sin(PI * r * 2.0) * wave
		var drop := 0.011 if leaving else 0.016
		var delta := Vector3((0.011 if leaving else 0.015) * wave, -drop * wave + 0.006 * late, -0.021 * wave)
		var angle := Vector3(-5.0 * wave, 6.0 * late, (-10.0 if leaving else -14.0) * wave)
		_around(right, right.wrist.global_position, delta, angle, axes)
		_loosen(right, 0.68 * wave, r, leaving)
	for side: HeldHand in [left, right]:
		_elbows[side] = side.elbow_drop
		var mirror := 1.0 if side.right else -1.0
		side.elbow_drop += Vector3(mirror * (0.038 * weight - 0.014 * lead), -0.030 * weight, 0.026 * lead)
