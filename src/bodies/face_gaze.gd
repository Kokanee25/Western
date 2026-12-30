class_name FaceGaze
extends Node
## A talking man's eyes and head on a target (a node, or a point): his eye shapes (look_left,
## look_right, look_up, look_down: tools/faces/talking_face.py) carry the first eye_range degrees,
## measured from where his head really points this frame, so the eyes stay on the target while the
## head catches up; his head (HumanBody.pose_offsets) takes the rest of a big turn. Blinks now and
## then (shut fast, open slower, now and then twice) and on a big jump; on a face near him his eyes go
## about it (an eye, the other, the mouth). Its numbers are GazeTuning's
## (config/gaze.tres).
##
## Add as a child of a HumanBody built from a talking model: `var g := FaceGaze.new(); g.body = man;
## g.target = player_camera; man.add_child(g)`. With `auto` off, call step(delta) yourself (the face
## lab does, a fixed step a frame). Who a man looks at is his brain's call; this only looks.

## Every weight is sent again this often (s), moved or not.
const RESEND := 0.5
const SHAPES := [&"look_left", &"look_right", &"look_up", &"look_down", &"blink_l", &"blink_r"]

var body: HumanBody
## The node looked at (its position; a Camera3D's is the player's eyes), or `target_point` if none.
var target: Node3D
var target_point := Vector3.ZERO
var tuning: GazeTuning
## Drive the blinks too (off when something else does, a take for one).
var blinks := true
## Stepped from _process; off: call step() yourself.
var auto := true
## Off: his eyes ahead, his head his pose's (the shapes and pose_offsets let go).
var active := true
## Off: only his eyes look (his head stays his pose's: aiming, the gun's).
var head := true
## His blinks come this many times as often (0: none start).
var blink_rate := 1.0
## His lids held at least this far shut (0 open .. 1 shut: out cold, dead).
var lids := 0.0
## Degrees added to his head's turn (pose_offsets' axes): his speech's nod (FaceSpeech).
var nod := Vector3.ZERO
## His head tipped by what he's doing (a nod at Harlan, a laugh's head back: CivilianBrain), over
## his speech's own nods (`nod` is FaceSpeech's while he talks).
var tip := Vector3.ZERO
## Degrees his head lifts with his breath now (FaceLife, #2127 step 4), over all of those.
var breath := 0.0
## What he's looking at is a face (FaceLife's call): near enough, his eyes dart about it; `face_talking`
## while that face is saying something (the mouth draws more of the darts).
var on_face := false
var face_talking := false
var rng_seed := 0

var _faces: Array[MeshInstance3D] = []
var _index := []         # per face, per SHAPES entry: its blend shape (-1: none)
var _drive := []         # per SHAPES entry: each [face, blend shape] that has it
var _sent := PackedFloat32Array()   # per SHAPES entry: the weight they have now (-1: not known, send it)
var _resend_in := 0.0
var _eye_local := Vector3.ZERO   # his eyes' midpoint in his head part's space
var _eye := Vector2.ZERO          # degrees: left (+) / up (+), in his head's frame, as drawn
var _head := Vector2.ZERO         # degrees: left (+) / up (+), his head's offset over his pose
var _last_goal := Vector2.ZERO
var _micro := Vector2.ZERO
var _micro_in := 0.0
var _dart := Vector2.ZERO         # m on the face he's looking at: its left (+) / up (+) from between the eyes
var _dart_in := 0.0
var _again := false               # another blink follows this one
var _blink_in := 0.0
var _blink_t := -1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if tuning == null:
		tuning = load("res://config/gaze.tres")
	_rng.seed = rng_seed
	_blink_in = _rng.randf_range(tuning.blink_every.x, tuning.blink_every.y)
	_micro_in = _rng.randf_range(tuning.micro_every.x, tuning.micro_every.y)
	if body == null and get_parent() is HumanBody:
		body = get_parent()
	_find_faces()


func _process(delta: float) -> void:
	if auto:
		var t := Prof.start()
		step(delta)
		Prof.stop(&"faces", t)  # (People; FaceLife steps it itself, timed there)


## The shapes found on his head: false if he has no look shapes (not a talking model).
func has_face() -> bool:
	return not _faces.is_empty()


func _find_faces() -> void:
	_faces.clear()
	_index.clear()
	if body == null:
		return
	for c in body.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var am := mi.mesh as ArrayMesh
		if am == null or am.get_blend_shape_count() == 0:
			continue
		var ids := []
		for s: StringName in SHAPES:
			ids.append(mi.find_blend_shape_by_name(s))
		if ids[0] >= 0:
			_faces.append(mi)
			_index.append(ids)
	_drive = drive_of(_faces, _index, SHAPES.size())
	_sent.resize(SHAPES.size())
	_sent.fill(-1.0)
	# His own eyes (his talking model's report: its eyeballs' middle), else the anatomy's.
	var rig: Dictionary = PeopleBodies.report(body.body_model).get("facerig", {})
	var mid := Vector3.ZERO
	if rig.has("eye_centre"):
		var c: Array = rig.eye_centre
		mid = Vector3(c[0], c[1], c[2])
	else:
		var r: Dictionary = body.anatomy.structure(&"eye_r")
		var l: Dictionary = body.anatomy.structure(&"eye_l")
		if not r.is_empty() and not l.is_empty():
			mid = 0.5 * ((r.a as Vector3) + (l.a as Vector3))
	_eye_local = mid - body.anatomy.segment_center(&"head")


func step(delta: float) -> void:
	if body == null or not body.parts.has(&"head") or _faces.is_empty():
		return
	var head := body.parts[&"head"] as Node3D
	var goal_eye := Vector2.ZERO
	var goal_head := Vector2.ZERO
	if active:
		# (A man looked at may be out of the world, not freed: ValleyFolk.give_back.)
		var at := target.global_position if target != null and target.is_inside_tree() else target_point
		var eye := head.global_transform * _eye_local
		var darting := on_face and at.distance_to(eye) <= tuning.dart_near
		# The target in his body's frame (where he faces), for how far his head should go ...
		goal_head = _angles(body.global_transform.basis.inverse() * (at - eye))
		var big := maxf(absf(goal_head.x), absf(goal_head.y))
		var k := smoothstep(tuning.eye_comfort * 0.5, tuning.eye_comfort, big)
		goal_head = Vector2(clampf(goal_head.x * tuning.head_share * k, -tuning.head_yaw_max, tuning.head_yaw_max),
				clampf(goal_head.y * tuning.head_share * k, -tuning.head_pitch_max, tuning.head_pitch_max))
		if not head:
			goal_head = Vector2.ZERO
		# ... and in his head's frame as it is now, for his eyes (they cover what it hasn't yet).
		goal_eye = _angles(head.global_transform.basis.inverse() * (at - eye))
		if darting:
			_dart_in -= delta
			if _dart_in <= 0.0:
				_dart_in = _rng.randf_range(tuning.dart_every.x, tuning.dart_every.y)
				_dart = dart_spot(_rng.randf(), _rng.randf(), tuning.dart_mouth_talking if face_talking else tuning.dart_mouth, tuning)
			# (Small angles: a spot's metres over the distance. Its left is his right.)
			goal_eye += Vector2(-_dart.x, _dart.y) * rad_to_deg(1.0 / maxf(at.distance_to(eye), 0.3))
		if blinks and (goal_eye - _last_goal).length() > tuning.blink_on_shift and _blink_t < 0.0 \
				and _rng.randf() < tuning.blink_shift_chance:
			_blink_t = 0.0
		_last_goal = goal_eye
	_head = _head.lerp(goal_head, 1.0 - exp(-delta / tuning.head_time))
	_micro_in -= delta
	if _micro_in <= 0.0:
		_micro_in = _rng.randf_range(tuning.micro_every.x, tuning.micro_every.y)
		_micro = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * tuning.micro
	_eye = _eye.lerp(goal_eye + (_micro if active else Vector2.ZERO), 1.0 - exp(-delta / tuning.eye_time))
	# His head over his pose: HumanBody's pose axes (degrees; x tips his head up, y turns it to his
	# left: checked in the face lab, --mode=gaze --check).
	if active or not _head.is_zero_approx() or nod != Vector3.ZERO or tip != Vector3.ZERO:
		body.pose_offsets[&"head"] = Vector3(_head.y + breath, _head.x, 0.0) + nod + tip
	var blink := 0.0
	if blinks:
		_blink_in -= delta * blink_rate
		if _blink_in <= 0.0 and _blink_t < 0.0:
			_blink_t = 0.0
		if _blink_t >= 0.0:
			_blink_t += delta
			var u := _blink_t / tuning.blink_time
			blink = blink_shape(u, tuning.blink_shut, tuning.blink_held)
			if u >= 1.0:
				_blink_t = -1.0
				_again = not _again and _rng.randf() < tuning.blink_double
				_blink_in = 0.0 if _again else _rng.randf_range(tuning.blink_every.x, tuning.blink_every.y)
		blink = maxf(blink, lids)
	var e := _eye / tuning.eye_range
	var w := [maxf(e.x, 0.0), maxf(-e.x, 0.0), maxf(e.y, 0.0), maxf(-e.y, 0.0), blink, blink]
	_resend_in -= delta
	if _resend_in <= 0.0 or not blinks:
		_resend_in = RESEND
		_sent.fill(-1.0)
	for k in (SHAPES.size() if blinks else 4):
		send(_drive[k], _sent, k, clampf(w[k], 0.0, 1.0))


## (#2127) `faces`' blend shapes by weight: per weight, each [face, blend shape] that has it.
static func drive_of(faces: Array[MeshInstance3D], index: Array, n: int) -> Array:
	var out := []
	for k in n:
		var on := []
		for f in faces.size():
			if index[f][k] >= 0:
				on.append([faces[f], index[f][k]])
		out.append(on)
	return out


## Weight `k` put on the faces that have it, only when it has moved: a man's meshes times his shapes, every
## tick, was most of what a still face cost. (Its writer owns the shape; RESEND puts right a mesh swapped.)
static func send(on: Array, sent: PackedFloat32Array, k: int, w: float) -> void:
	if absf(w - sent[k]) < 0.0005 and (w > 0.0 or sent[k] == 0.0):
		return
	sent[k] = w
	for o: Array in on:
		(o[0] as MeshInstance3D).set_blend_shape_value(o[1], w)


## A blink's lids (0 open .. 1 shut) at `u` of its length: shut over the first `shut` of it, held `held`,
## open over the rest, eased at each end.
static func blink_shape(u: float, shut: float, held: float) -> float:
	if u <= 0.0 or u >= 1.0:
		return 0.0
	if u < shut:
		return smoothstep(0.0, 1.0, u / maxf(shut, 0.001))
	if u < shut + held:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (u - shut - held) / maxf(1.0 - shut - held, 0.001))


## A spot on a face to look at (m: its left +, up +, from between its eyes), by two chances `a`, `b` (0..1):
## the mouth for `mouth` of them, else one eye or the other.
static func dart_spot(a: float, b: float, mouth: float, t: GazeTuning) -> Vector2:
	if a < mouth:
		return Vector2((b - 0.5) * t.dart_eye, -t.dart_mouth_drop)
	return Vector2(t.dart_eye if b < 0.5 else -t.dart_eye, 0.0)


## Between his eyes, in the world.
func eyes_at() -> Vector3:
	return (body.parts[&"head"] as Node3D).global_transform * _eye_local


## A blink now (a start, a fright), unless one is under way.
func blink() -> void:
	if _blink_t < 0.0:
		_blink_t = 0.0


## Degrees (left +, up +) of a direction in a frame where he faces -Z and his left is -X.
static func _angles(d: Vector3) -> Vector2:
	if d.length_squared() < 1e-8:
		return Vector2.ZERO
	return Vector2(rad_to_deg(atan2(-d.x, -d.z)), rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())))


## Where he's looking now, degrees (left +, up +) from his body's facing: head and eyes together.
func looking() -> Vector2:
	return _head + _eye
