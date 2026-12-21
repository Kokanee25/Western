class_name TryBrawlArms
extends Node3D
## `try brawl` (#2141): your fists, on the game's own arms. The hands are `HeldHand`s under the camera, as the
## shove's and the running arms' are, so with `try fps` on they're ChatGPT's (TryRig, chosen when built) and
## off they're the game's. ChatGPT's lab posed private arms (Harlan V31-G, its sack coat's lapel fits); none
## of that comes: the poses here are camera-space places for the hands, solved to the shoulder by the
## arm's own IK (HeldHand.shoulder, elbow_pole), the fingers curled by HeldHand.grasp.
##
## Each hand's place this frame comes from TryBrawl: `up` (0 hidden .. 1 in the guard), `cover` (the guard
## at your temples), a punch (`punch_k` out along `punch_to`), a wind-up (`wind`), or a grip (`grip_at`, a
## camera-space point on his lapel, with `grip_k` how far there).

var hands: Array[HeldHand] = []
var up := 0.0
var cover := 0.0
## Per hand [right, left]: the punch's reach out (0..1) and where to (camera space), the wind-up drawn back
## (0..1), the grip's point (camera space) and how far there.
var punch_k := [0.0, 0.0]
var punch_to := [Vector3.ZERO, Vector3.ZERO]
var wind := [0.0, 0.0]
var grip_k := [0.0, 0.0]
var grip_at := [Vector3.ZERO, Vector3.ZERO]


func _ready() -> void:
	name = "BrawlFists"
	for right in [true, false]:
		var h := HeldHand.new(right)
		h.name = "Right" if right else "Left"
		add_child(h)
		h.shoulder = ShotgunViewmodel.SHOULDER_R if right else ShotgunViewmodel.SHOULDER_L
		h.elbow_pole = ShotgunViewmodel.ELBOW_POLE_R if right else ShotgunViewmodel.ELBOW_POLE_L
		hands.append(h)
	for mi in find_children("*", "MeshInstance3D", true, false):
		Layers.hold(mi as MeshInstance3D)
	visible = false


## Lay the hands for this frame.
func pose() -> void:
	var show := up > 0.01 or (grip_k[0] as float) > 0.01 or (grip_k[1] as float) > 0.01
	visible = show
	if not show:
		return
	var f := TryBrawl.cfg("fists")
	for i in 2:
		var h := hands[i]
		var right := i == 0
		var side := 1.0 if right else -1.0
		var guard := _v(f.guard_r if right else f.guard_l)
		var covered := _v(f.cover_r if right else f.cover_l)
		# Hidden below the frame, up into the guard.
		var at := guard + Vector3(0.0, -(1.0 - smoothstep(0.0, 1.0, up)) * 0.35, 0.05 * (1.0 - up))
		at = at.lerp(covered, smoothstep(0.0, 1.0, cover))
		# The wind-up: drawn back and out, the shoulder turned (a haymaker).
		var w := float(wind[i])
		at += Vector3(0.07 * side, 0.03, 0.13) * w
		# The punch: out from the guard to the point, straight (a jab) or round from the side (wound up).
		var pk := float(punch_k[i])
		if pk > 0.0:
			var to: Vector3 = punch_to[i]
			var arc := Vector3(0.12 * side, 0.02, 0.0) * sin(pk * PI) * float(_hook[i])
			at = at.lerp(to, pk) + arc
		var gk := float(grip_k[i])
		var fist := Basis.IDENTITY
		if right:
			fist = Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))
		else:
			fist = Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))
		# The guard turns the fists thumb-up a little; the cover more, the knuckles to the sky.
		fist = Basis(Vector3(0, 0, 1), deg_to_rad(-40.0 * side * (1.0 - pk))) * fist
		fist = Basis(Vector3(1, 0, 0), deg_to_rad(55.0 * cover)) * fist
		if gk > 0.0:
			# Hands on his lapels: palms at his chest, fingers up and closing on the cloth.
			var palm := Basis(Vector3(0, 0, 1 if right else -1), Vector3(-1 if right else 1, 0, 0), Vector3(0, -1, 0))
			palm = Basis(Vector3(0, 0, 1), deg_to_rad(-25.0 * side)) * palm
			at = at.lerp(grip_at[i], smoothstep(0.0, 1.0, gk))
			fist = fist.slerp(palm, smoothstep(0.0, 1.0, gk)) if fist.is_conformal() and palm.is_conformal() else palm
		h.position = at
		h.basis = fist.orthonormalized()
		var curl := lerpf(95.0, 70.0, gk)
		for fn: String in HeldHand.FINGERS:
			h.grasp(fn, curl)
		h.thumb_pose(Vector3(10.0, 0.0, 35.0 * (1.0 - gk)), lerpf(40.0, 20.0, gk), lerpf(30.0, 15.0, gk))


## A punch round from the side (a wound-up haymaker) rather than straight (a jab), per hand.
var _hook := [0.0, 0.0]


func hook(i: int, k: float) -> void:
	_hook[i] = k


static func _v(a: Variant) -> Vector3:
	var arr := a as Array
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
