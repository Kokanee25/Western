class_name HandModel
extends Node3D
## Your right hand gripping a revolver (RevolverModel's local space): a HeldHand (a Studio man's
## painted, skinned hand), its palm on the right grip panel, the middle, ring and little fingers wrapped round the front strap to the left
## panel, the index finger along the frame and onto the trigger, the thumb up by the hammer; the
## wrist straight behind the grip and the forearm back, a little down and out to the right.
## Finger by finger, so a finger can later be shot away and seen to be gone.

## The hand in the gun's space: its index knuckle by the top of the front strap, turned with the
## grip's rake (RevolverModel's Grip: 22 degrees).
const HAND_POS := Vector3(0.027, -0.009, 0.0)
const HAND_ROT := Vector3(-22.0, 0.0, 0.0)
## The forearm from the wrist, in the gun's space: back, a little down and out to the right, nearly
## in line with the hand (a one-handed hold keeps the wrist straight behind the grip).
const FOREARM := Vector3(0.25, -0.2, 0.95)
## The grip fingers closed round the walnut and the trigger finger on the trigger, at rest and
## squeezed (HeldHand.grasp: each finger's joints bend together; the gun lab's `views.gd --fit`
## closes each until it touches).
const GRIP := {"middle": 64.0, "ring": 62.0, "little": 58.0}
const TRIGGER_REST := 25.0
const TRIGGER_PULL := 38.0
## The thumb (its root's turn, then its two bends): resting high on the left of the frame behind
## the cylinder, and on top of the hammer's spur to cock it (`views.gd --fit`, clear of the steel).
const THUMB_REST := [Vector3(-24.0, -36.0, 24.0), 45.0, 40.0]
const THUMB_COCK := [Vector3(48.0, 36.0, 60.0), 45.0, 40.0]
## The thumb on the spur as the hammer goes back: [the hammer's degrees, a thumb pose] a row. The
## painted hands keep one pose; Harlan's are fitted to the spur (config/fp_holds.json).
const THUMB_SPUR := [
	[0.0, Vector3(48.0, 36.0, 60.0), 45.0, 40.0], [6.0, Vector3(48.0, 36.0, 60.0), 45.0, 40.0],
	[12.0, Vector3(48.0, 36.0, 60.0), 45.0, 40.0], [18.0, Vector3(48.0, 36.0, 60.0), 45.0, 40.0],
	[24.0, Vector3(48.0, 36.0, 60.0), 45.0, 40.0]]
## The trigger finger off the trigger, laid straight along the frame's right side above the guard
## (its root's turn, then its two bends, as the thumb's): where it sits until you aim or fire.
const INDEX_OFF := [Vector3(0.0, 0.0, 0.0), 0.0, 0.0]

var held: HeldHand
var index: Array[Node3D] = []
var thumb: Array[Node3D] = []
var fingers := {}  # name -> Array[Node3D] segments

var _trigger := 0.0
var _off := 0.0
var _thumb_reach := 0.0
var _thumb_hammer := 0.0
## Off the grip to load and back, the hand's path bows this far (m, the gun's space, at its middle):
## out from the gun's right side, up and back (#1566, Sean's spec: it never goes through the frame).
const LOAD_ARC := Vector3(0.03, 0.015, 0.045)
## Off the grip, loading (`set_loading`): how far (0..1), and the pinch it goes to.
var _load := 0.0
## The fingers lead the hand (#1572, Sean): coming back they're closed on the grip by `FINGERS_LEAD` of
## the travel, seated on the wood before the left lets go; going out they're in the pinch by then.
## `_fingers` is their own share (0 on the grip .. 1 the pinch).
const FINGERS_LEAD := 0.6
var _fingers := 0.0
var _load_grip := {}
var _load_thumb: Array = []
var _grip: Dictionary
var _grip_curl := {}
var _grip_at: Transform3D


func _ready() -> void:
	_build()


func _build() -> void:
	held = HeldHand.new(true)
	held.name = "Held"
	var place: Array = HeldHand.hold("colt.hand", [HAND_POS, HAND_ROT])
	held.position = place[0]
	held.rotation_degrees = place[1]
	add_child(held)
	held.build()
	held.aim_forearm(FOREARM)
	# The arm bends at the elbow from your right shoulder (HeldHand.shoulder).
	held.shoulder = ShotgunViewmodel.SHOULDER_R
	held.elbow_pole = ShotgunViewmodel.ELBOW_POLE_R
	_grip_at = held.transform
	_grip = HeldHand.hold("colt.grip", GRIP)
	_grip_curl = HeldHand.holds().get("colt.grip_curl", {}) if (HeldHand.metahuman() or HeldHand.metahuman_holds) else {}
	for f: String in _grip:
		_grasp_grip(f, 0.0, _grip[f])
	for f: String in held.fingers:
		var bones: Array[Node3D] = []
		bones.assign(held.fingers[f])
		fingers[f] = bones
	index = fingers["index"]
	thumb = fingers["thumb"]
	set_trigger(0.0)
	set_thumb(0.0)


## 0 = finger resting on the trigger, 1 = squeezed. `off` 1 lays it along the frame instead.
func set_trigger(amount: float, off := 0.0) -> void:
	_trigger = amount
	_off = off
	if held == null:
		return
	var on := lerpf(HeldHand.hold("colt.trigger_rest", TRIGGER_REST), HeldHand.hold("colt.trigger_pull", TRIGGER_PULL), amount)
	# Loading, it leaves the frame for the pinch (`set_loading`).
	on = lerpf(on, float(_load_grip.get("index", on)), _fingers)
	off *= 1.0 - _fingers
	if off <= 0.0:
		held.grasp("index", on)
		return
	# Off the trigger: the knuckle's turn and the bends blended from the trigger's curl (a grasp's
	# bends, HeldHand.GRASP) to the finger laid along the frame.
	var o: Array = HeldHand.hold("colt.index_off", INDEX_OFF)
	var g: Array = HeldHand.GRASP
	held.pose_finger("index", (o[0] as Vector3) * off + Vector3(0.0, 0.0, -on * float(g[0])) * (1.0 - off),
			lerpf(on * float(g[1]), float(o[1]), off), lerpf(on * float(g[2]), float(o[2]), off))


## 0 = thumb resting on the frame, 1 = its pad on the hammer's spur, wherever the hammer is
## (`hammer_deg` back from rest): the thumb rides the spur down as it cocks (`colt.thumb_spur`,
## fitted to the spur at five angles).
func set_thumb(amount: float, hammer_deg := -1.0) -> void:
	_thumb_reach = amount
	if hammer_deg >= 0.0:
		_thumb_hammer = hammer_deg
	if held:
		var r: Array = HeldHand.hold("colt.thumb_rest", THUMB_REST)
		var c: Array = _on_spur(_thumb_hammer)
		var root := (r[0] as Vector3).lerp(c[0], amount)
		var b1 := lerpf(r[1], c[1], amount)
		var b2 := lerpf(r[2], c[2], amount)
		if _fingers > 0.0 and _load_thumb.size() == 3:
			root = root.lerp(_load_thumb[0], _fingers)
			b1 = lerpf(b1, _load_thumb[1], _fingers)
			b2 = lerpf(b2, _load_thumb[2], _fingers)
		held.thumb_pose(root, b1, b2)


## The thumb's pose with its pad on the spur, the hammer `deg` back: between the fitted rows.
func _on_spur(deg: float) -> Array:
	var rows: Array = HeldHand.hold("colt.thumb_spur", THUMB_SPUR)
	if rows.is_empty():
		return HeldHand.hold("colt.thumb_cock", THUMB_COCK)
	for i in range(1, rows.size()):
		var a: Array = rows[i - 1]
		var b: Array = rows[i]
		if deg <= float(b[0]) or i == rows.size() - 1:
			var k := clampf(inverse_lerp(float(a[0]), float(b[0]), deg), 0.0, 1.0)
			return [(a[1] as Vector3).lerp(b[1], k), lerpf(a[2], b[2], k), lerpf(a[3], b[3], k)]
	return [rows[0][1], rows[0][2], rows[0][3]]


## A grip finger `k` of the way from its hold on the grip to `to` (a grasp's bend, loading). On the
## grip (#1557, Sean: "on the grip and squeezed together"), where `colt.grip_curl` names the finger,
## its three bends are set one by one (the outer joints bent on so the tip lies on the far panel, as a
## hand round a narrow grip closes) and its knuckle is turned sideways towards the finger above
## (degrees, towards the thumb positive), closing the gaps: [knuckle, middle, last, sideways].
func _grasp_grip(f: String, k: float, to: float) -> void:
	var g: Array = HeldHand.GRASP
	var c: Array = _grip_curl.get(f, [])
	if c.size() < 4:
		held.grasp(f, lerpf(float(_grip[f]), to, k))
		return
	held.curl(f, [lerpf(float(c[0]), to * float(g[0]), k), lerpf(float(c[1]), to * float(g[1]), k),
			lerpf(float(c[2]), to * float(g[2]), k)])
	var bones: Array = held.fingers.get(f, [])
	if not bones.is_empty():
		(bones[0] as Node3D).rotation.x = deg_to_rad(float(c[3]) * (1.0 - k))


## The hand off the grip, to load (#1455: the gun's in the left hand and this one works the gate, the
## rod and the rounds). `k` 0 on the grip .. 1 at `at` (the hand's place in this node's space), its
## fingers going from the grip to `grip` (HeldHand.grasp a finger) and `thumb` (a thumb pose): a
## pinch. On the way it swings out to the gun's right, up and back (LOAD_ARC), not through the frame.
func set_loading(k: float, at: Transform3D, grip: Dictionary, thumb: Array) -> void:
	if k <= 0.0 and _load <= 0.0:
		return
	_fingers = fingers_share(k, _load, _fingers)
	_load = k
	_load_grip = grip
	_load_thumb = thumb
	var t := _grip_at.interpolate_with(at, k)
	t.origin += LOAD_ARC * sin(k * PI)
	held.transform = t
	for f: String in _grip:
		_grasp_grip(f, _fingers, float(grip.get(f, _grip[f])))
	set_trigger(_trigger, _off)
	set_thumb(_thumb_reach)


## The fingers' share at `k` of the hand's travel (0 on the grip .. 1 at the gate), from `was` (the
## travel before) and `share` (theirs before): ahead of the hand whichever way it goes, done by
## `FINGERS_LEAD` of the travel; turning back midway they hold till the hand's way catches them up.
static func fingers_share(k: float, was: float, share: float) -> float:
	var ahead := smoothstep(0.0, FINGERS_LEAD, k)            # going out: the pinch by 60%
	var behind := smoothstep(1.0 - FINGERS_LEAD, 1.0, k)     # coming back: the grip by 60%
	if k > was:
		share = maxf(share, ahead)
	elif k < was:
		share = minf(share, behind)
	return clampf(share, behind, ahead)
