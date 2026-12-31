class_name HorseGait
extends RefCounted
## A horse's walk and trot, posed as he goes (#2154: the horse that pulls the saloon's rotten rail post): there's
## no clip of it (tools/blender/horse.py makes an idle), so his legs are worked out from the ground he covers.
##
## - **Each hoof's planted while it's down:** over its share of the stride (DUTY) it goes back under him exactly
##   as fast as he goes forward, then it's picked up and carried on to its next place. Diagonal pairs go together
##   (a trot; backing up is the same two beats).
## - **The leg follows the hoof:** two bones each (shoulder to knee, knee to fetlock; hip to hock, hock to
##   fetlock), the angle at the joint by the cosine rule, the knee folding forward and the hock back.
## - A stride's length and beat for his speed: Hoyt & Taylor 1981 and the usual figures for a 15-hand horse (a
##   3.5 m/s trot takes ~1.4 strides a second).

const LEGS := [
	# [pivot, joint, fetlock, hoof side's phase, the joint folds (-1 forward: a knee; 1 back: a hock), shoulder blade]
	["upperarm.L", "cannon.L", "pastern.L", 0.0, -1.0, "scapula.L"],
	["upperarm.R", "cannon.R", "pastern.R", 0.5, -1.0, "scapula.R"],
	["thigh.L", "hcannon.L", "hpastern.L", 0.5, 1.0, ""],
	["thigh.R", "hcannon.R", "hpastern.R", 0.0, 1.0, ""],
]
## The share of a stride each hoof's down.
const DUTY := 0.42
## How high a hoof's carried at the top of its swing (m) at a trot.
const LIFT := 0.16
## The hind hooves' middle place behind where they stand at rest (m): he reaches back under way.
const HIND_BACK := 0.1

## Where he is in his stride (0..1), and his speed along himself (m/s, backing less than nothing).
var phase := 0.0
var speed := 0.0
## How far he's turning (rad/s): his neck and head go into it.
var turning := 0.0
var _rest := {}  # bone -> its place at rest, the horse's space


## Strides a second at `v`.
static func beat(v: float) -> float:
	return clampf(0.75 + 0.2 * absf(v), 0.75, 1.9)


## On by `delta` at the speed he's going.
func step(delta: float) -> void:
	phase = fposmod(phase + signf(speed) * beat(speed) * delta, 1.0)


## A hoof's place off its middle one at `u` of its stride: [forward (m), up (m)].
func hoof(u: float) -> Vector2:
	var v := absf(speed)
	var reach := v * DUTY / beat(v)  # the ground he covers while it's down
	var go := clampf(v / 1.2, 0.0, 1.0)
	if u < DUTY:
		return Vector2(lerpf(0.5, -0.5, u / DUTY) * reach, 0.0)
	var s := (u - DUTY) / (1.0 - DUTY)
	return Vector2(lerpf(-0.5, 0.5, smoothstep(0.0, 1.0, s)) * reach, sin(s * PI) * LIFT * go)


## His skeleton posed at this place in his stride, over his rest.
func pose(h: Horse) -> void:
	var sk := h.skeleton
	sk.reset_bone_poses()
	if _rest.is_empty():
		for l: Array in LEGS:
			for b: String in [l[0], l[1], l[2]]:
				_rest[b] = h.bone_at(b)
	var go := clampf(absf(speed) / 1.2, 0.0, 1.0)
	# His back rises and falls twice a stride, a little low between.
	var bob := sin(phase * TAU * 2.0) * 0.022 * go - 0.045 * go
	h.shift_body(Vector3(0.0, bob, 0.0))
	h.turn_bone("body", Vector3.BACK, sin(phase * TAU * 2.0 + 0.7) * 0.012 * go)
	for i in LEGS.size():
		var l: Array = LEGS[i]
		var off := hoof(fposmod(phase + float(l[3]), 1.0))
		var want: Vector3 = _rest[l[2]] + Vector3(-off.x, off.y, 0.0)
		if l[4] > 0.0:
			want.x += HIND_BACK * go
		if l[5] != "":
			# The shoulder blade goes with the leg: half of its swing.
			h.turn_bone(l[5], Vector3.BACK, off.x * -0.3)
		var a := h.bone_at(l[0])
		var k := h.bone_at(l[1])
		var f := h.bone_at(l[2])
		var l1 := Vector2(k.x - a.x, k.y - a.y).length()
		var l2 := Vector2(f.x - k.x, f.y - k.y).length()
		var to := Vector2(want.x - a.x, want.y - a.y)
		var d := clampf(to.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.002)
		var at_pivot := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
		var line := to.angle()
		# (Down the leg from its pivot: turned toward -X is clockwise seen from +Z.)
		var upper := line + at_pivot * float(l[4])
		var knee := Vector2(a.x, a.y) + Vector2.from_angle(upper) * l1
		var lower := (Vector2(a.x, a.y) + to.normalized() * d - knee).angle()
		var t1 := wrapf(upper - Vector2(k.x - a.x, k.y - a.y).angle(), -PI, PI)
		var t2 := wrapf(lower - Vector2(f.x - k.x, f.y - k.y).angle(), -PI, PI) - t1
		h.turn_bone(l[0], Vector3.BACK, t1)
		h.turn_bone(l[1], Vector3.BACK, t2)
		# The hoof flat while it's down; its toe hangs as it's carried.
		h.turn_bone(l[2], Vector3.BACK, -(t1 + t2 + (off.x * -0.3 if l[5] != "" else 0.0)) + off.y / LIFT * 0.7)
	# Head up, and round the way he's going; the tail out behind.
	for b: String in ["neck1", "neck2", "neck3"]:
		h.turn_bone(b, Vector3.BACK, -0.07 * go)
		h.turn_bone(b, Vector3.UP, clampf(turning * 0.12, -0.2, 0.2))
	h.turn_bone("tail1", Vector3.BACK, 0.45 * go)
