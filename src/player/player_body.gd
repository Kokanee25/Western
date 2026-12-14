class_name PlayerBody
extends Node3D
## The body you see when you look down: shirt and vest, gun belt and holster, legs and boots.
## Placeholder primitives until real character models. The head, hat and arms only cast shadows,
## so your shadow on the street is a whole person without blocking the camera.

const HIP_HEIGHT := 0.95
const CROUCH_HIP_HEIGHT := 0.5
const THIGH := 0.46
const SHIN := 0.41
## The body sits a little behind the eyes; looking down pushes it further back so you see your boots.
const BACK_OFFSET := 0.08
const LOOK_DOWN_BACK_OFFSET := 0.26
## What you wear, and your skin: the hands and sleeves holding your guns are a Studio man's own
## (HeldHand.MODEL, Sean's), so your body wears his colours: the median of his painted texture over
## his upper arm (the shirt), his chest (the vest) and his hand (the skin).
const SHIRT := Color(0.72, 0.68, 0.65)
const VEST := Color(0.12, 0.1, 0.11)
const SKIN := Color(0.65, 0.44, 0.36)

var _hips: Node3D
var _torso: Node3D
var _thighs: Array[Node3D] = []
## The painted legs (PlayerLegs), left then right, where the man's model is there.
var legs: Array[PlayerLegs] = []
var _knees: Array[Node3D] = []
var _stride_amount := 0.0
var _holstered_grip: MeshInstance3D

static var _materials := {}


func _ready() -> void:
	_build()


func _build() -> void:
	_hips = Node3D.new()
	_hips.name = "Hips"
	_hips.position = Vector3(0.0, HIP_HEIGHT, BACK_OFFSET)
	add_child(_hips)

	_torso = Node3D.new()
	_torso.name = "Torso"
	_hips.add_child(_torso)
	_box(_torso, "Shirt", Vector3(0.36, 0.56, 0.2), Vector3(0.0, 0.31, 0.0), _mat(&"shirt", SHIRT))
	_box(_torso, "Vest", Vector3(0.37, 0.4, 0.21), Vector3(0.0, 0.3, 0.0), _mat(&"vest", VEST))
	_box(_torso, "Belt", Vector3(0.38, 0.06, 0.215), Vector3(0.0, 0.04, 0.0), _mat(&"leather", Color(0.36, 0.2, 0.1)))
	_box(_torso, "Buckle", Vector3(0.05, 0.04, 0.01), Vector3(0.0, 0.04, -0.11), _mat(&"brass", Color(0.7, 0.55, 0.25), 0.6))
	_box(_torso, "Holster", Vector3(0.05, 0.22, 0.1), Vector3(0.215, -0.08, 0.0), _mat(&"leather", Color(0.36, 0.2, 0.1)))
	_holstered_grip = _box(_torso, "RevolverGrip", Vector3(0.035, 0.1, 0.035), Vector3(0.215, 0.06, 0.03), _mat(&"walnut", Color(0.2, 0.12, 0.07)))
	_holstered_grip.rotation.x = deg_to_rad(-25.0)
	_holstered_grip.visible = false  # the gun starts in your hand

	# Shadow-only parts: you never see them, the sun does.
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_sphere(_torso, "Head", 0.11, Vector3(0.0, 0.72, -0.02), _mat(&"skin", SKIN)).cast_shadow = shadow
	_cylinder(_torso, "HatBrim", 0.23, 0.02, Vector3(0.0, 0.8, -0.02), _mat(&"hat", Color(0.3, 0.22, 0.15))).cast_shadow = shadow
	_cylinder(_torso, "HatCrown", 0.11, 0.13, Vector3(0.0, 0.87, -0.02), _mat(&"hat", Color(0.3, 0.22, 0.15))).cast_shadow = shadow
	for side in [-1.0, 1.0]:
		var arm := _capsule(_torso, "Arm", 0.05, 0.62, Vector3(side * 0.23, 0.26, 0.0), _mat(&"shirt", SHIRT))
		arm.cast_shadow = shadow

	for side in [-1.0, 1.0]:
		var thigh := Node3D.new()
		thigh.name = "ThighL" if side < 0.0 else "ThighR"
		thigh.position = Vector3(side * 0.1, 0.0, 0.0)
		_hips.add_child(thigh)
		_capsule(thigh, "Thigh", 0.08, THIGH + 0.08, Vector3(0.0, -THIGH * 0.5, 0.0), _mat(&"trousers", Color(0.3, 0.27, 0.24)))
		var knee := Node3D.new()
		knee.name = "Knee"
		knee.position = Vector3(0.0, -THIGH, 0.0)
		thigh.add_child(knee)
		_capsule(knee, "Shin", 0.065, SHIN, Vector3(0.0, -SHIN * 0.5, 0.0), _mat(&"trousers", Color(0.3, 0.27, 0.24)))
		_box(knee, "Boot", Vector3(0.11, 0.2, 0.27), Vector3(0.0, -SHIN + 0.02, -0.05), _mat(&"boot", Color(0.17, 0.1, 0.06)))
		_thighs.append(thigh)
		_knees.append(knee)
		# The painted man's own leg and boot over the pivots (#1882), the capsules kept only where his
		# model isn't there.
		var leg := PlayerLegs.make(side, thigh, knee, HIP_HEIGHT)
		if leg:
			leg.position = thigh.position
			_hips.add_child(leg)
			legs.append(leg)
			for n: Node in thigh.find_children("*", "MeshInstance3D", true, false):
				(n as MeshInstance3D).visible = false


## Show the revolver's grip in the holster (holstered) or not (in your hand).
## Sat in a chair (PlayerSeat): update_pose sits the legs.
var seated := false
## The hips over the floor sat (m): the kit chair's seat is 0.47.
const SEAT_HIP_HEIGHT := 0.52


func set_gun_holstered(holstered: bool) -> void:
	if _holstered_grip:
		_holstered_grip.visible = holstered


## Pose the body for this frame. crouch is 0 (standing) to 1 (crouched); stride_phase counts head
## bobs, two per stride; pitch is the view pitch in degrees.
func update_pose(delta: float, speed: float, crouch: float, on_floor: bool, stride_phase: float, pitch: float) -> void:
	var look_down := clampf(-pitch / 80.0, 0.0, 1.0)
	if seated:
		# Sat in a chair (PlayerSeat): hips on the seat, thighs out level over it, shins down.
		_hips.position = Vector3(0.0, SEAT_HIP_HEIGHT, BACK_OFFSET + LOOK_DOWN_BACK_OFFSET * look_down)
		_stride_amount = 0.0
		for i in 2:
			_thighs[i].rotation.x = deg_to_rad(88.0)
			_knees[i].rotation.x = deg_to_rad(-92.0)
		return
	_hips.position = Vector3(0.0, lerpf(HIP_HEIGHT, CROUCH_HIP_HEIGHT, crouch), BACK_OFFSET + LOOK_DOWN_BACK_OFFSET * look_down)
	var target_stride := clampf(speed / 3.0, 0.0, 1.3) if on_floor else 0.3
	_stride_amount = move_toward(_stride_amount, target_stride, delta * 4.0)
	var swing := sin(stride_phase * PI) * 0.45 * _stride_amount
	for i in 2:
		var s := swing if i == 0 else -swing
		var thigh_angle := lerpf(s, deg_to_rad(80.0), crouch)
		var knee_angle := lerpf(-maxf(0.0, -s) * 1.4 - 0.05, deg_to_rad(-120.0), crouch)
		_thighs[i].rotation.x = thigh_angle
		_knees[i].rotation.x = knee_angle
	_walk_thigh = _thighs[1].rotation.x
	_walk_knee = _knees[1].rotation.x


## How far a kick drives your hip forward as the leg goes out (m).
const KICK_HIPS := 0.25


## Your right leg in a kick (PlayerShove.leg): drawn up (x: thigh forward, knee bent under it)
## and out straight (y: the knee opening, the boot out level with your hip at his belly), over
## whatever the walk had.
func kick_leg(lift: Vector2, room := 99.0) -> void:
	if _thighs.size() < 2:
		return
	# Something to meet ahead, past the straight leg's reach: the hips drive in behind the boot (#1914), up
	# to `kick_hip_reach`, so it lands on it, never short in the air.
	_hip_extra = 0.0
	if lift.y > 0.0 and room < 90.0 and legs.size() > 1:
		_hip_extra = clampf(room - KICK_TOE - _reach_full(), 0.0, ShoveTuning.t().kick_hip_reach)
	_kick_pose(lift)
	# Against something close (a door) the boot stops at it and the knee stays bent: never through it.
	if lift.y > 0.0 and legs.size() > 1 and _boot_ahead() > room - KICK_TOE + 0.005:
		var lo := 0.0
		var hi := lift.y
		for _i in 6:
			var mid := (lo + hi) * 0.5
			_kick_pose(Vector2(lift.x, mid))
			if _boot_ahead() > room - KICK_TOE:
				hi = mid
			else:
				lo = mid
		_kick_pose(Vector2(lift.x, lo))


## How far the kicking boot is ahead of your middle (m).
func _boot_ahead() -> float:
	var l := legs[1]
	l.pose()
	return -(_hips.transform * l.boot()).z


## The kick's leg over the walk's: the walk's angles kept so a lift of zero leaves them.
var _walk_thigh := 0.0
var _walk_knee := 0.0


func _kick_pose(lift: Vector2) -> void:
	# A push kick drives the hip in behind the boot (the leg's root: the torso stays out of view).
	_thighs[1].position.z = -(KICK_HIPS + _hip_extra) * lift.y
	# The painted leg (#1882) hangs from the hips where it was made: it takes only the reach's extra
	# drive, so the boot lands on what's ahead (the capsules' KICK_HIPS was never his).
	if legs.size() > 1:
		legs[1].position.z = _thighs[1].position.z + KICK_HIPS * lift.y
	if lift == Vector2.ZERO:
		return
	var up := maxf(lift.x, lift.y)
	_thighs[1].rotation.x = lerpf(_walk_thigh, deg_to_rad(lerpf(ShoveTuning.t().kick_chamber_thigh, KICK_THIGH, lift.y)), up)
	_knees[1].rotation.x = lerpf(_walk_knee, deg_to_rad(lerpf(-112.0, -6.0, lift.y)), up)


## How far ahead the boot's toe would be with the leg straight out (m, from your middle).
func _reach_full() -> float:
	var thigh := _thighs[1].rotation.x
	var knee := _knees[1].rotation.x
	var z := _thighs[1].position.z
	_thighs[1].rotation.x = deg_to_rad(KICK_THIGH)
	_knees[1].rotation.x = deg_to_rad(-6.0)
	_thighs[1].position.z = -(KICK_HIPS + _hip_extra)
	var lz := legs[1].position.z
	legs[1].position.z = -_hip_extra
	var far := _boot_ahead()
	_thighs[1].rotation.x = thigh
	_knees[1].rotation.x = knee
	_thighs[1].position.z = z
	legs[1].position.z = lz
	return far


## The hips' drive past `KICK_HIPS` this kick (m), to meet what's ahead.
var _hip_extra := 0.0


## The thigh at the kick's full drive (degrees forward of hanging): the boot a little over the hip,
## where you see it come in at the bottom of your view (Sean, 2026-12-13: "that kick is still not
## looking good").
const KICK_THIGH := 100.0
## The boot's toe ahead of its ankle (m): what meets the door.
const KICK_TOE := 0.14


func _box(parent: Node3D, n: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _instance(parent, n, mesh, pos, mat)


func _sphere(parent: Node3D, n: String, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return _instance(parent, n, mesh, pos, mat)


func _cylinder(parent: Node3D, n: String, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	return _instance(parent, n, mesh, pos, mat)


func _capsule(parent: Node3D, n: String, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 4
	return _instance(parent, n, mesh, pos, mat)


func _instance(parent: Node3D, n: String, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _mat(id: StringName, color: Color, metallic := 0.0) -> StandardMaterial3D:
	if not _materials.has(id):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.85
		m.metallic = metallic
		_materials[id] = m
	return _materials[id]
