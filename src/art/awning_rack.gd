extends RefCounted
## The roller is rigid. Its ends can drop independently as either wall
## fastening pulls out. The upper seam above the mounting plates stays put.
const HALF := 1.39
const CENTRE := Vector3(0, -0.569, 1.168)
const AXLE := Vector3(0, -0.7, 0)
const DROP := Vector3(0, -0.65, -0.53)
var failed := 0
var swing := Vector2.ZERO
var _rate := Vector2.ZERO
var _roller: Node3D
var _arms: Array[Node3D] = []
var _materials: Array[ShaderMaterial] = []
var _shift := Vector3.ZERO
var _slope := Vector3.ZERO


func build(frame: Node3D, iron: Material) -> Node3D:
	const Trim := preload("res://src/art/occidental_threshold.gd")
	_roller = Node3D.new()
	_roller.name = "Roller"
	frame.add_child(_roller)
	_roller.position = CENTRE
	Trim._piece(_roller, Vector3(3.02, 0.05, 0.05), Vector3.ZERO, iron)
	for side in [-1, 1]:
		var x: float = side * HALF
		var bracket := Node3D.new()
		bracket.name = "LeftArm" if side < 0 else "RightArm"
		frame.add_child(bracket)
		_arms.append(bracket)
		bracket.position = CENTRE + Vector3.RIGHT * x
		var arm := Trim._piece(bracket, Vector3(0.03, 0.036, 1.20), (AXLE - CENTRE) * 0.5, iron)
		arm.rotation.x = -0.112
		Trim._piece(bracket, Vector3(0.055, 0.63, 0.052), Vector3(0, -0.47, -0.025) - CENTRE, iron)
		Trim._join(bracket)
	return _roller


func bind(fabric: ShaderMaterial) -> void:
	_materials.append(fabric)
	_set_offsets(fabric)


func _set_offsets(fabric: ShaderMaterial) -> void:
	fabric.set_shader_parameter(&"roller_shift", _shift)
	fabric.set_shader_parameter(&"roller_slope", _slope)


func strike(hit: Vector2, work: float) -> void:
	# Apportion the captured energy by leverage along the span and across
	# the two mounts. A glancing hit near the wall barely loads the arms.
	var load_at_roller := work * hit.y
	for i in 2:
		var share := hit.x if i == 1 else 1.0 - hit.x
		if load_at_roller * share > 205.0 and not (failed & (1 << i)):
			failed |= 1 << i
			_rate[i] = 1.6


func restore(mask: int) -> void:
	failed = mask & 3
	swing = _target()
	_pose()


func _target() -> Vector2:
	return Vector2(failed & 1, (failed >> 1) & 1)


func step(delta: float) -> void:
	if failed == 0:
		return
	var goal := _target()
	if swing == goal and _rate == Vector2.ZERO:
		return
	var dt := minf(delta, 1.0 / 30.0)
	_rate += ((goal - swing) * 105.0 - _rate * 12.5) * dt
	swing += _rate * dt
	if swing.distance_to(goal) + _rate.length() < 0.001:
		swing = goal
		_rate = Vector2.ZERO
	_pose()


func _pose() -> void:
	var axis := DROP * (swing.y - swing.x)
	axis.x = sqrt(4.0 * HALF * HALF - axis.length_squared())
	axis /= 2.0 * HALF
	_slope = axis - Vector3.RIGHT
	# Shorten the horizontal projection at the loose end only.
	_shift = DROP * (swing.x + swing.y) * 0.5
	_shift.x = (1.0 - axis.x) * HALF * signf(swing.x - swing.y)
	_roller.transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, axis)), CENTRE + _shift)
	for i in 2:
		_arms[i].position = _roller.transform * Vector3((2 * i - 1) * HALF, 0, 0)
		# Once freed, the iron arm hangs from its pin on the roller.
		_arms[i].rotation.x = -1.17 * swing[i]
	for material in _materials:
		_set_offsets(material)


## Invert the same linear interpolation used by the fabric vertex shader
## so a fall beyond a pulled-in edge misses, and a second hit lands lower.
func sheet_point(p: Vector3, depth: float) -> Vector3:
	if not failed:
		return p
	var q := p
	for j in 5:
		var offset := _shift + _slope * q.x
		var fraction := clampf(p.z / (depth + offset.z), 0.0, 1.3)
		q = p - fraction * offset
	return q


func displacement(x: float, fraction: float) -> Vector3:
	return (_shift + x * _slope) * fraction


func roller_local(point: Vector3) -> Vector3:
	var x := (point.x - _shift.x) / (1.0 + _slope.x)
	return point - displacement(x, 1.0)
